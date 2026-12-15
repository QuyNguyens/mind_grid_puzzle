import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../data/repositories/age_gate_repository.dart';

/// Cancellation guard bound to a single Age Gate submission attempt.
///
/// Prevents a slow or timed-out asynchronous callback from mutating state,
/// initializing ads, or dismissing the gate after a timeout or dialog disposal.
class AgeGateSubmissionGuard {
  bool _cancelled = false;

  /// True once this attempt has timed out, been superseded, or the dialog closed.
  bool get isCancelled => _cancelled;

  /// True while this attempt is still the active, non-expired submission.
  bool get isActive => !_cancelled;

  /// Marks this submission attempt stale so late completions become no-ops.
  void cancel() {
    _cancelled = true;
  }
}

/// Neutral, non-leading age-screening modal dialog for Google Play Families
/// and AdMob compliance in Mind Grid.
///
/// Guarantees:
/// 1. Neutral presentation of 3 age options with equal visual weight (no preselection).
/// 2. Collects only coarse age bracket (`'child'`, `'teen'`, `'older'`), never DOB or PII.
/// 3. Non-dismissible until persistence succeeds; system Back cannot bypass (`PopScope`).
/// 4. Safe generation/cancellation guard preventing duplicate submissions and
///    blocking late asynchronous completions after timeout.
class AgeGateDialog extends StatefulWidget {
  const AgeGateDialog({
    super.key,
    required this.onAgeSelected,
    this.saveTimeout = const Duration(seconds: 6),
  });

  /// Asynchronous callback persisting and applying the selected age category
  /// (`'child'`, `'teen'`, or `'older'`).
  /// Must inspect [guard.isCancelled] before committing UI transitions or
  /// triggering post-verification side effects.
  final Future<void> Function(String category, AgeGateSubmissionGuard guard)
      onAgeSelected;

  /// Maximum time allowed per selection attempt before surfacing a retry error.
  final Duration saveTimeout;

  @override
  State<AgeGateDialog> createState() => _AgeGateDialogState();
}

class _AgeGateDialogState extends State<AgeGateDialog> {
  bool _isSaving = false;
  String? _savingCategory;
  String? _errorMessage;
  int _attemptGeneration = 0;
  AgeGateSubmissionGuard? _activeGuard;

  @override
  void dispose() {
    _activeGuard?.cancel();
    super.dispose();
  }

  Future<void> _handleSelection(String category) async {
    if (_isSaving) return;
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    _activeGuard?.cancel();
    final guard = AgeGateSubmissionGuard();
    _activeGuard = guard;
    final int attemptId = ++_attemptGeneration;

    setState(() {
      _isSaving = true;
      _savingCategory = category;
      _errorMessage = null;
    });

    try {
      await widget.onAgeSelected(category, guard).timeout(
        widget.saveTimeout,
        onTimeout: () {
          guard.cancel();
          throw TimeoutException('Age selection timed out');
        },
      );

      // Only close if this exact attempt is still active and was not cancelled.
      if (mounted && guard.isActive && attemptId == _attemptGeneration) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      guard.cancel();
      debugPrint('[AgeGate] onAgeSelected error: $e');
      if (mounted && attemptId == _attemptGeneration) {
        setState(() {
          _isSaving = false;
          _savingCategory = null;
          _errorMessage = isVi
              ? 'Không thể lưu xác minh độ tuổi. Vui lòng thử lại.'
              : 'Failed to save age verification. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    final title = isVi ? 'Xác minh độ tuổi' : 'Age Verification';
    final message = isVi
        ? 'Vui lòng chọn nhóm tuổi của bạn để đảm bảo trải nghiệm an toàn và phù hợp:'
        : 'Please select your age group to ensure a safe and age-appropriate experience:';
    final labelUnder16 = isVi ? 'Dưới 16 tuổi' : 'Under 16';
    final label16To17 = isVi ? '16–17 tuổi' : '16–17';
    final label18Plus = isVi ? 'Từ 18 tuổi trở lên' : '18 and above';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic _) {
        // Age verification is mandatory; system Back cannot bypass it.
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.45),
                width: 1.5,
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.backgroundPrimary,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.7),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      size: 34,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_errorMessage != null) ...<Widget>[
                    Container(
                      key: const ValueKey<String>('age_gate_error_banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.errorSurface.withValues(alpha: 0.65),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(12)),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.55),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: Color(0xFFF87171),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFFFCA5A5),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _AgeOptionButton(
                    key: const ValueKey<String>('age_option_under_16'),
                    label: labelUnder16,
                    isLoading: _isSaving &&
                        _savingCategory == AgeGateRepository.categoryChild,
                    onTap: _isSaving
                        ? null
                        : () =>
                            _handleSelection(AgeGateRepository.categoryChild),
                  ),
                  const SizedBox(height: 12),
                  _AgeOptionButton(
                    key: const ValueKey<String>('age_option_16_to_17'),
                    label: label16To17,
                    isLoading: _isSaving &&
                        _savingCategory == AgeGateRepository.categoryTeen,
                    onTap: _isSaving
                        ? null
                        : () =>
                            _handleSelection(AgeGateRepository.categoryTeen),
                  ),
                  const SizedBox(height: 12),
                  _AgeOptionButton(
                    key: const ValueKey<String>('age_option_18_or_older'),
                    label: label18Plus,
                    isLoading: _isSaving &&
                        _savingCategory == AgeGateRepository.categoryOlder,
                    onTap: _isSaving
                        ? null
                        : () =>
                            _handleSelection(AgeGateRepository.categoryOlder),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AgeOptionButton extends StatelessWidget {
  const _AgeOptionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.backgroundPrimary,
            borderRadius: const BorderRadius.all(Radius.circular(14)),
            border: Border.all(
              color: AppColors.accent.withValues(alpha: isEnabled ? 0.45 : 0.18),
              width: 1.4,
            ),
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.accent,
                    ),
                  )
                : Text(
                    label,
                    style: TextStyle(
                      color: isEnabled ? Colors.white : Colors.white38,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
