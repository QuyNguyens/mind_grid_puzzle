import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/game_audio_service.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../ads/application/ad_providers.dart';
import '../../../age_gate/application/age_gate_providers.dart';
import '../../../age_gate/presentation/widgets/age_gate_dialog.dart';
import '../../../gameplay/application/game_providers.dart';
import '../../../gameplay/presentation/widgets/how_to_play_dialog.dart';
import '../../../resources/application/resource_providers.dart';
import '../../../resources/domain/entities/daily_play_state.dart';
import '../../../resources/presentation/dialogs/daily_play_ad_dialog.dart';
import '../../../settings/application/sound_settings_notifier.dart';
import '../../../settings/presentation/widgets/privacy_policy_dialog.dart';
import '../../application/campaign_providers.dart';
import '../navigation/campaign_navigator.dart';
import '../widgets/chapter_card.dart';
import '../widgets/continue_level_card.dart';
import '../widgets/game_background_widget.dart';
import '../widgets/game_icon_widget.dart';

/// Primary Home screen of Mind Grid (promoted Chapter Selection screen).
///
/// Enforces fail-closed startup gating:
/// - Renders ONLY a neutral verification/loading shell while [AgeVerificationStatus]
///   is unresolved (never exposes the interactive Home screen prior to age verification).
/// - Uses generation-guarded submissions to prevent timeout continuation races.
/// - For verified `'older'` (18+) users, resolves Google UMP/GDPR consent via
///   [AdMobFamiliesConfigCoordinator.gatherAdultConsentIfNeeded] before initializing ads,
///   without ever blocking gameplay when consent is unavailable or denied.
class ChapterSelectionScreen extends ConsumerStatefulWidget {
  const ChapterSelectionScreen({
    super.key,
    @visibleForTesting this.initialAgeCategory,
    @visibleForTesting this.ageGateSaveTimeout = const Duration(seconds: 6),
  });

  static const int totalPossibleStars =
      AppConstants.totalCampaignLevels * 3; // 300 stars

  /// Optional initial age category override for deterministic widget tests.
  final String? initialAgeCategory;

  /// Configurable timeout passed to [AgeGateDialog] for deterministic timeout tests.
  final Duration ageGateSaveTimeout;

  @override
  ConsumerState<ChapterSelectionScreen> createState() =>
      _ChapterSelectionScreenState();
}

class _ChapterSelectionScreenState
    extends ConsumerState<ChapterSelectionScreen> {
  AgeVerificationStatus _ageVerificationStatus = AgeVerificationStatus.loading;
  bool _isCheckingAgeGate = false;
  bool _isAgeGateDialogOpen = false;
  int _submissionGeneration = 0;

  @override
  void initState() {
    super.initState();
    if (AgeGateRepository.isValidCategory(widget.initialAgeCategory)) {
      _ageVerificationStatus = AgeVerificationStatus.verified;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_checkAgeGate());
        }
      });
    }
  }

  bool _ensureAgeVerified() {
    if (_ageVerificationStatus == AgeVerificationStatus.verified) {
      return true;
    }
    unawaited(_checkAgeGate());
    return false;
  }

  Future<void> _checkAgeGate() async {
    if (_isCheckingAgeGate || _isAgeGateDialogOpen || !mounted) return;
    _isCheckingAgeGate = true;
    bool shouldRetry = false;

    final AgeGateRepository ageRepo = ref.read(ageGateRepositoryProvider);
    final AdMobFamiliesConfigCoordinator coordinator =
        ref.read(adMobFamiliesCoordinatorProvider);

    try {
      final String? ageCategory = await ageRepo.getVerifiedAgeCategory();
      if (!mounted) return;

      if (AgeGateRepository.isValidCategory(ageCategory)) {
        final bool alreadyConfiguredForAge = coordinator.isConfigured &&
            coordinator.targetAgeCategory == ageCategory;
        if (!alreadyConfiguredForAge) {
          final AdMobConfigResult configResult =
              await coordinator.applyConfiguration(ageCategory: ageCategory);
          if (!mounted) return;
          if (configResult.success) {
            unawaited(_completeConsentSdkInitAndPreload(coordinator));
          } else {
            ref.read(rewardedAdServiceProvider).clearUnconfiguredAd();
          }
        } else if (!coordinator.isReadyForAds) {
          unawaited(_completeConsentSdkInitAndPreload(coordinator));
        }

        if (!mounted) return;
        setState(() {
          _ageVerificationStatus = AgeVerificationStatus.verified;
        });
        return;
      }

      // Missing, invalid, or corrupt age -> invalidate any stale in-memory state.
      coordinator.invalidateUnverifiedState();
      if (coordinator.isMobileAdsInitialized) {
        ref.read(rewardedAdServiceProvider).clearUnconfiguredAd();
      }
      setState(() {
        _ageVerificationStatus = AgeVerificationStatus.requiresSelection;
      });
      await _showAgeGateDialog(ageRepo, coordinator);
    } catch (e) {
      debugPrint('[AgeGate] Storage read error during verification: $e');
      coordinator.invalidateUnverifiedState();
      if (coordinator.isMobileAdsInitialized) {
        ref.read(rewardedAdServiceProvider).clearUnconfiguredAd();
      }
      if (!mounted) return;
      setState(() {
        _ageVerificationStatus = AgeVerificationStatus.storageError;
      });
      shouldRetry = await _showStorageErrorDialog();
    } finally {
      _isCheckingAgeGate = false;
    }

    if (shouldRetry && mounted) {
      unawaited(_checkAgeGate());
    }
  }

  /// Completes applicable UMP consent (strictly for verified `'older'` adults),
  /// then initializes MobileAds and preloads rewarded ads only when permitted.
  /// Never blocks the game if UMP consent is unavailable, denied, or errors out.
  Future<void> _completeConsentSdkInitAndPreload(
    AdMobFamiliesConfigCoordinator coordinator,
  ) async {
    if (coordinator.isAdultUser) {
      final consentResult = await coordinator.gatherAdultConsentIfNeeded();
      if (!mounted) return;
      if (!consentResult.canRequestAds) {
        ref.read(rewardedAdServiceProvider).clearUnconfiguredAd();
        return;
      }
    }

    final bool initialized = await coordinator.initializeMobileAds();
    if (!mounted) return;
    final RewardedAdService adService = ref.read(rewardedAdServiceProvider);
    if (initialized && coordinator.isReadyForAds) {
      adService.reloadAd();
    } else {
      adService.clearUnconfiguredAd();
    }
  }

  Future<void> _showAgeGateDialog(
    AgeGateRepository ageRepo,
    AdMobFamiliesConfigCoordinator coordinator,
  ) async {
    if (_isAgeGateDialogOpen || !mounted) return;
    _isAgeGateDialogOpen = true;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => AgeGateDialog(
          saveTimeout: widget.ageGateSaveTimeout,
          onAgeSelected: (String category, AgeGateSubmissionGuard guard) async {
            final int submissionGen = ++_submissionGeneration;

            // 1. Persist first; write errors bubble up and keep the gate locked.
            await ageRepo.persistAgeCategory(category);

            // Abort cleanly if this attempt timed out or was superseded while persisting.
            if (guard.isCancelled ||
                submissionGen != _submissionGeneration ||
                !mounted) {
              return;
            }

            // 2. Apply Families RequestConfiguration strictly after persistence succeeds.
            final AdMobConfigResult configResult =
                await coordinator.applyConfiguration(ageCategory: category);

            // Abort cleanly if timed out or superseded during config apply.
            if (guard.isCancelled ||
                submissionGen != _submissionGeneration ||
                !mounted) {
              return;
            }

            if (configResult.success) {
              // 3. Resolve UMP consent (for 'older' only), initialize MobileAds,
              //    and reload ads asynchronously so gameplay is never blocked.
              unawaited(_completeConsentSdkInitAndPreload(coordinator));
            } else {
              ref.read(rewardedAdServiceProvider).clearUnconfiguredAd();
            }

            setState(() {
              _ageVerificationStatus = AgeVerificationStatus.verified;
            });
          },
        ),
      );
    } finally {
      _isAgeGateDialogOpen = false;
    }
  }

  Future<bool> _showStorageErrorDialog() async {
    if (_isAgeGateDialogOpen || !mounted) return false;
    _isAgeGateDialogOpen = true;
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    try {
      final bool? result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(20)),
              side: BorderSide(
                color: AppColors.error.withValues(alpha: 0.65),
                width: 1.5,
              ),
            ),
            icon: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFF87171),
              size: 40,
            ),
            title: Text(
              isVi ? 'Lỗi bộ nhớ cục bộ' : 'Storage Access Error',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            content: Text(
              isVi
                  ? 'Không thể đọc thông tin xác minh độ tuổi trên thiết bị. Vui lòng thử lại để tiếp tục.'
                  : 'Unable to read age verification data from device storage. Please retry to continue.',
              style: const TextStyle(
                color: Color(0xFFCBD5E1),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            actions: <Widget>[
              ElevatedButton(
                key: const ValueKey<String>('storage_error_retry_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.backgroundPrimary,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.buttonRetry),
              ),
            ],
          ),
        ),
      );
      return result ?? false;
    } finally {
      _isAgeGateDialogOpen = false;
    }
  }

  /// Neutral dark verification splash rendered while Age Gate status is unresolved.
  /// Prevents even a single frame of interactive Home UI exposure prior to verification.
  Widget _buildNeutralVerificationShell() {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        key: const ValueKey<String>('age_gate_neutral_shell'),
        backgroundColor: AppColors.backgroundPrimary,
        body: GameBackgroundWidget(
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GameIconWidget(size: 56),
                  const SizedBox(height: 14),
                  const Text(
                    AppConstants.appName,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                  if (_ageVerificationStatus ==
                      AgeVerificationStatus.loading) ...[
                    const SizedBox(height: 20),
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Strictly never render the interactive Home screen before age verification succeeds.
    if (_ageVerificationStatus != AgeVerificationStatus.verified) {
      return _buildNeutralVerificationShell();
    }

    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';
    final campaignProgressAsync = ref.watch(campaignProgressProvider);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final dailyPlayState = ref.watch(dailyPlayNotifierProvider);
    final soundSettings = ref.watch(soundSettingsProvider);
    final isSoundOn = soundSettings.sfxEnabled || soundSettings.bgmEnabled;
    final hasSavedSession =
        ref.watch(hasSavedActiveSessionProvider).value ?? false;
    final chapters = levelRepo.getAllChapters();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        key: const ValueKey<String>('mind_grid_home_screen'),
        backgroundColor: AppColors.backgroundPrimary,
        body: campaignProgressAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                isVi
                    ? 'Không thể tải tiến độ chiến dịch: $err'
                    : 'Error loading campaign progress: $err',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ),
          data: (campaignProgress) {
            final currentLevel = levelRepo.getLevelById(
                  campaignProgress.highestUnlockedLevelId,
                ) ??
                levelRepo.getLevelById('c1_l01');
            final currentChapter = currentLevel != null
                ? levelRepo.getChapterInfo(currentLevel.chapterId)
                : null;
            final isAllCompleted = campaignProgress.completedLevelsCount >=
                AppConstants.totalCampaignLevels;

            return Column(
              children: [
                // Fixed Top Header + Player Statistics Strip
                Material(
                  color: AppColors.backgroundPrimary,
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Row 1: Brand Icon + Full Title + Action Icons
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const GameIconWidget(size: 32),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      AppConstants.appName,
                                      maxLines: 2,
                                      softWrap: true,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        height: 1.18,
                                        color: Colors.white,
                                        letterSpacing: 0.25,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // 1. How to Play icon
                                      _buildHeaderIconButton(
                                        tooltip: l10n.howToPlay,
                                        icon: Icons.menu_book_rounded,
                                        color: AppColors.accent,
                                        onPressed: () {
                                          if (!_ensureAgeVerified()) return;
                                          ref
                                              .read(gameAudioServiceProvider)
                                              .triggerLightHaptic();
                                          showDialog<void>(
                                            context: context,
                                            builder: (_) =>
                                                const HowToPlayDialog(),
                                          );
                                        },
                                      ),

                                      // 2. Sound Toggle icon
                                      _buildHeaderIconButton(
                                        tooltip: isSoundOn
                                            ? l10n.soundEnabled
                                            : l10n.soundDisabled,
                                        icon: isSoundOn
                                            ? Icons.volume_up_rounded
                                            : Icons.volume_off_rounded,
                                        color: isSoundOn
                                            ? AppColors.accent
                                            : Colors.white60,
                                        onPressed: () {
                                          if (!_ensureAgeVerified()) return;
                                          ref
                                              .read(gameAudioServiceProvider)
                                              .triggerLightHaptic();
                                          ref
                                              .read(
                                                soundSettingsProvider.notifier,
                                              )
                                              .toggleSound();
                                        },
                                      ),

                                      // 3. Privacy Policy icon
                                      _buildHeaderIconButton(
                                        tooltip: l10n.privacyPolicy,
                                        icon: Icons.privacy_tip_outlined,
                                        color: Colors.white70,
                                        onPressed: () {
                                          if (!_ensureAgeVerified()) return;
                                          ref
                                              .read(gameAudioServiceProvider)
                                              .triggerLightHaptic();
                                          showDialog<void>(
                                            context: context,
                                            builder: (_) =>
                                                const PrivacyPolicyDialog(),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Row 2: Player Statistics (Plays, Total Stars, Level Progress)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                              child: Row(
                                children: [
                                  // 1. Remaining Plays (tappable to earn more via Ad Dialog)
                                  Expanded(
                                    child: _buildStatCard(
                                      icon: Icons.bolt_rounded,
                                      iconColor: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? const Color(0xFFC084FC)
                                          : const Color(0xFFF87171),
                                      valueText:
                                          '${dailyPlayState.totalAttemptsRemaining}/${DailyPlayState.defaultDailyFreeAttempts}',
                                      valueColor: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? const Color(0xFFE9D5FF)
                                          : const Color(0xFFFECACA),
                                      label: isVi ? 'Lượt chơi' : 'Plays',
                                      labelColor: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? const Color(0xFFD8B4FE)
                                          : const Color(0xFFFCA5A5),
                                      backgroundColor: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? const Color(0xFF2E1065)
                                              .withValues(alpha: 0.75)
                                          : const Color(0xFF7F1D1D)
                                              .withValues(alpha: 0.65),
                                      borderColor: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? AppColors.replay
                                              .withValues(alpha: 0.5)
                                          : AppColors.error
                                              .withValues(alpha: 0.55),
                                      onTap: () {
                                        if (!_ensureAgeVerified()) return;
                                        ref
                                            .read(gameAudioServiceProvider)
                                            .triggerLightHaptic();
                                        DailyPlayAdDialog.show(context);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // 2. Total Stars Earned
                                  Expanded(
                                    child: _buildStatCard(
                                      icon: Icons.star_rounded,
                                      iconColor: const Color(0xFFFBBF24),
                                      valueText:
                                          '${campaignProgress.totalStars}/${ChapterSelectionScreen.totalPossibleStars}',
                                      valueColor: const Color(0xFFFEF3C7),
                                      label: isVi ? 'Tổng sao' : 'Stars',
                                      labelColor: const Color(0xFFFDE68A),
                                      backgroundColor: const Color(0xFF451A03)
                                          .withValues(alpha: 0.75),
                                      borderColor: AppColors.warning
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // 3. Current Level Progress
                                  Expanded(
                                    child: _buildStatCard(
                                      icon: Icons.emoji_events_rounded,
                                      iconColor: const Color(0xFF34D399),
                                      valueText:
                                          '${campaignProgress.completedLevelsCount}/${AppConstants.totalCampaignLevels}',
                                      valueColor: const Color(0xFFD1FAE5),
                                      label: isVi ? 'Màn chơi' : 'Levels',
                                      labelColor: const Color(0xFFA7F3D0),
                                      backgroundColor: const Color(0xFF064E3B)
                                          .withValues(alpha: 0.75),
                                      borderColor: AppColors.success
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Main Scrollable Campaign Content
                Expanded(
                  child: GameBackgroundWidget(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 680),
                        child: ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(top: 6, bottom: 24),
                          children: [
                            // 1. Primary Action: Continue / Active Level Card
                            if (currentLevel != null && currentChapter != null)
                              ContinueLevelCard(
                                level: currentLevel,
                                chapter: currentChapter,
                                hasActiveSavedSession: hasSavedSession,
                                isAllCompleted: isAllCompleted,
                                onContinue: () {
                                  if (!_ensureAgeVerified()) return;
                                  CampaignNavigator.openLevel(
                                    context,
                                    ref,
                                    level: currentLevel,
                                  );
                                },
                              ),

                            // 2. Secondary Action: How to Play Card
                            _buildHowToPlayCard(context, l10n, isVi),

                            // 3. Chapter List (All 5 Chapters)
                            for (final chapter in chapters)
                              Builder(
                                builder: (context) {
                                  final levels = levelRepo
                                      .getLevelsByChapter(chapter.chapterId);
                                  final isUnlocked = campaignProgress
                                      .isLevelUnlocked(chapter.firstLevelId);

                                  int completedCount = 0;
                                  int chapterStars = 0;
                                  for (final lvl in levels) {
                                    final progress = campaignProgress
                                        .getLevelProgress(lvl.id);
                                    if (progress.isCompleted) {
                                      completedCount++;
                                    }
                                    chapterStars += progress.bestStars;
                                  }

                                  final isCurrentChapter = isUnlocked &&
                                      currentLevel?.chapterId ==
                                          chapter.chapterId &&
                                      completedCount < chapter.totalLevels;

                                  return ChapterCard(
                                    chapter: chapter,
                                    completedLevels: completedCount,
                                    totalStars: chapterStars,
                                    isUnlocked: isUnlocked,
                                    isCurrent: isCurrentChapter,
                                    onTap: () {
                                      if (!_ensureAgeVerified()) return;
                                      CampaignNavigator.openChapterDetail(
                                        context,
                                        ref,
                                        chapter: chapter,
                                        isUnlocked: isUnlocked,
                                      );
                                    },
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderIconButton({
    required String tooltip,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      style: const ButtonStyle(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      constraints: const BoxConstraints(
        minWidth: 38,
        minHeight: 40,
      ),
      padding: const EdgeInsets.all(6),
      visualDensity: VisualDensity.compact,
      icon: Icon(
        icon,
        color: color,
        size: 21,
      ),
      onPressed: onPressed,
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required String valueText,
    required Color valueColor,
    required String label,
    required Color labelColor,
    required Color backgroundColor,
    required Color borderColor,
    VoidCallback? onTap,
  }) {
    final cardContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    valueText,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: valueColor,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: labelColor,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: cardContent,
      );
    }
    return cardContent;
  }

  Widget _buildHowToPlayCard(
    BuildContext context,
    AppLocalizations l10n,
    bool isVi,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F2B48)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.35),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!_ensureAgeVerified()) return;
            ref.read(gameAudioServiceProvider).triggerLightHaptic();
            showDialog<void>(
              context: context,
              builder: (_) => const HowToPlayDialog(),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.howToPlay,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isVi
                            ? 'Tìm hiểu luật ghi nhớ & tái hiện bảng màu'
                            : 'Learn the memory & color recall rules',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: AppColors.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
