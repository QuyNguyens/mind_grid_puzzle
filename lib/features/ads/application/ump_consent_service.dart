import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Immutable snapshot of Google User Messaging Platform (UMP) consent resolution
/// for verified adult (`'older'`) users.
@immutable
class UmpConsentResult {
  const UmpConsentResult({
    required this.canRequestAds,
    required this.consentStatus,
    required this.isPrivacyOptionsRequired,
    this.errorMessage,
  });

  /// True only when UMP reports that the app has completed required consent steps
  /// and is permitted to request ads (`ConsentInformation.instance.canRequestAds()`).
  final bool canRequestAds;

  /// Latest [ConsentStatus] reported by UMP.
  final ConsentStatus consentStatus;

  /// True when an in-app Privacy Options entry point is required (e.g., EEA/UK/CH).
  final bool isPrivacyOptionsRequired;

  /// Diagnostic error details if consent update or form presentation failed.
  final String? errorMessage;

  static const UmpConsentResult unavailable = UmpConsentResult(
    canRequestAds: false,
    consentStatus: ConsentStatus.unknown,
    isPrivacyOptionsRequired: false,
    errorMessage: 'Consent information unavailable',
  );
}

/// Low-level gateway abstracting `google_mobile_ads` UMP platform channels
/// for deterministic testing without live native UMP SDK calls.
abstract class UmpConsentGateway {
  Future<void> requestConsentInfoUpdate(ConsentRequestParameters params);
  Future<FormError?> loadAndShowConsentFormIfRequired();
  Future<FormError?> showPrivacyOptionsForm();
  Future<bool> canRequestAds();
  Future<ConsentStatus> getConsentStatus();
  Future<PrivacyOptionsRequirementStatus> getPrivacyOptionsRequirementStatus();
}

/// Production [UmpConsentGateway] backed directly by `google_mobile_ads: 9.2.0`.
class GoogleUmpConsentGateway implements UmpConsentGateway {
  const GoogleUmpConsentGateway();

  @override
  Future<void> requestConsentInfoUpdate(ConsentRequestParameters params) {
    final completer = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () {
        if (!completer.isCompleted) {
          completer.complete();
        }
      },
      (FormError error) {
        if (!completer.isCompleted) {
          completer.completeError(
            StateError('UMP consent update failed (${error.errorCode}): ${error.message}'),
          );
        }
      },
    );
    return completer.future;
  }

  @override
  Future<FormError?> loadAndShowConsentFormIfRequired() {
    final completer = Completer<FormError?>();
    ConsentForm.loadAndShowConsentFormIfRequired((FormError? formError) {
      if (!completer.isCompleted) {
        completer.complete(formError);
      }
    });
    return completer.future;
  }

  @override
  Future<FormError?> showPrivacyOptionsForm() {
    final completer = Completer<FormError?>();
    ConsentForm.showPrivacyOptionsForm((FormError? formError) {
      if (!completer.isCompleted) {
        completer.complete(formError);
      }
    });
    return completer.future;
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  @override
  Future<ConsentStatus> getConsentStatus() =>
      ConsentInformation.instance.getConsentStatus();

  @override
  Future<PrivacyOptionsRequirementStatus> getPrivacyOptionsRequirementStatus() =>
      ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
}

/// Fail-closed service managing Google UMP / GDPR consent gathering for
/// verified adult (`'older'`) users in Mind Grid.
///
/// Design invariants:
/// - Never called for `'child'`, `'teen'`, or unresolved Age Gate sessions.
/// - Never blocks gameplay if UMP is offline, unavailable, or returns an error;
///   instead returns `canRequestAds: false` so ad requests stay safely blocked.
/// - Serializes concurrent consent requests to avoid overlapping native forms.
class UmpConsentService {
  UmpConsentService({
    UmpConsentGateway? gateway,
    bool Function()? platformCheck,
    this.updateTimeout = const Duration(seconds: 10),
  })  : _gateway = gateway ?? const GoogleUmpConsentGateway(),
        _platformCheck = platformCheck ?? _defaultPlatformCheck;

  static final UmpConsentService instance = UmpConsentService();

  static bool _defaultPlatformCheck() =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  final UmpConsentGateway _gateway;
  final bool Function() _platformCheck;
  final Duration updateTimeout;

  Future<UmpConsentResult>? _inFlightGather;

  /// Requests updated UMP consent info for an adult (`tagForUnderAgeOfConsent: false`),
  /// presents the UMP consent form if required (EEA, UK, Switzerland, etc.),
  /// and returns the resulting [UmpConsentResult].
  Future<UmpConsentResult> gatherAdultConsent() {
    final existing = _inFlightGather;
    if (existing != null) return existing;

    final future = _executeGatherAdultConsent();
    _inFlightGather = future;
    future.whenComplete(() {
      if (identical(_inFlightGather, future)) {
        _inFlightGather = null;
      }
    });
    return future;
  }

  Future<UmpConsentResult> _executeGatherAdultConsent() async {
    if (!_platformCheck()) {
      return const UmpConsentResult(
        canRequestAds: false,
        consentStatus: ConsentStatus.unknown,
        isPrivacyOptionsRequired: false,
        errorMessage: 'Platform not supported for UMP consent',
      );
    }

    String? errorMessage;
    try {
      final params = ConsentRequestParameters(
        tagForUnderAgeOfConsent: false,
      );
      await _gateway.requestConsentInfoUpdate(params).timeout(updateTimeout);

      final formError = await _gateway.loadAndShowConsentFormIfRequired();
      if (formError != null) {
        errorMessage =
            'UMP consent form error (${formError.errorCode}): ${formError.message}';
        debugPrint('[UMP] $errorMessage');
      }
    } catch (e) {
      errorMessage = e.toString();
      debugPrint('[UMP] Adult consent gathering error: $e');
    }

    return _readCurrentStatus(priorError: errorMessage);
  }

  /// Presents Google UMP's Privacy Options form so adult users in regions where
  /// consent revocation/management is required (e.g. EEA/UK/CH) can update choices.
  Future<UmpConsentResult> showPrivacyOptionsForm() async {
    if (!_platformCheck()) {
      return UmpConsentResult.unavailable;
    }

    String? errorMessage;
    try {
      final formError = await _gateway.showPrivacyOptionsForm();
      if (formError != null) {
        errorMessage =
            'UMP privacy options error (${formError.errorCode}): ${formError.message}';
        debugPrint('[UMP] $errorMessage');
      }
    } catch (e) {
      errorMessage = e.toString();
      debugPrint('[UMP] Privacy options form error: $e');
    }

    return _readCurrentStatus(priorError: errorMessage);
  }

  Future<UmpConsentResult> _readCurrentStatus({String? priorError}) async {
    try {
      final canRequest = await _gateway.canRequestAds();
      final status = await _gateway.getConsentStatus();
      final privacyOptionsStatus =
          await _gateway.getPrivacyOptionsRequirementStatus();

      // Fail-closed: if consent is explicitly required or unknown, do not allow
      // personalized ad requests even if a stale flag reports otherwise.
      final safeCanRequest = canRequest &&
          (status == ConsentStatus.obtained ||
              status == ConsentStatus.notRequired);

      return UmpConsentResult(
        canRequestAds: safeCanRequest,
        consentStatus: status,
        isPrivacyOptionsRequired:
            privacyOptionsStatus == PrivacyOptionsRequirementStatus.required,
        errorMessage: priorError,
      );
    } catch (e) {
      debugPrint('[UMP] Failed to query consent status: $e');
      return UmpConsentResult(
        canRequestAds: false,
        consentStatus: ConsentStatus.unknown,
        isPrivacyOptionsRequired: false,
        errorMessage: priorError ?? e.toString(),
      );
    }
  }
}
