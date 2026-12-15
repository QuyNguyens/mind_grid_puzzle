import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/game_audio_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../campaign/application/campaign_providers.dart';
import '../../../campaign/domain/entities/puzzle_level.dart';
import '../../../campaign/presentation/formatters/level_display_formatter.dart';
import '../../../resources/application/resource_providers.dart';
import '../../../resources/domain/entities/consume_results.dart';
import '../../../resources/domain/entities/level_resource_state.dart';
import '../../../resources/presentation/dialogs/daily_play_ad_dialog.dart';
import '../../../resources/presentation/dialogs/hint_ad_dialog.dart';
import '../../../resources/presentation/dialogs/replay_ad_dialog.dart';
import '../../../resources/presentation/dialogs/restart_confirm_dialog.dart';
import '../../../resources/presentation/dialogs/shield_revival_dialog.dart';
import '../../application/game_controller.dart';
import '../../application/game_providers.dart';
import '../../domain/entities/game_phase.dart';
import '../../domain/entities/grid_color.dart';
import '../../domain/entities/mind_grid_board.dart';
import '../../domain/entities/memory_session.dart';
import '../../domain/services/star_rating_rules.dart';
import '../widgets/color_palette_bar.dart';
import '../widgets/game_over_dialog.dart';
import '../widgets/gameplay_header.dart';
import '../widgets/gameplay_hud.dart';
import '../widgets/mind_grid_board.dart';
import '../widgets/perspective_3d_flip_transition.dart';
import '../widgets/victory_dialog.dart';

/// Screen hosting the MindGrid Memory Engine and Campaign Gameplay.
class GameplayScreen extends ConsumerStatefulWidget {
  const GameplayScreen({
    super.key,
    this.campaignLevel,
  });

  /// Optional campaign level specification. If provided, starts or resumes this campaign level.
  final PuzzleLevel? campaignLevel;

  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  bool _isInitialized = false;
  bool _isRevivalDialogShowing = false;
  bool _isRestarting = false;

  /// Tracks the session ID for which a terminal dialog was already presented,
  /// preventing duplicate dialog triggers on rebuilds or repeated state updates.
  String? _presentedTerminalSessionId;

  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOutCubic,
    );

    final initialSession = ref.read(gameControllerProvider);
    _flipController.value =
        initialSession.phase == GamePhase.recalling ? 1.0 : 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _isInitialized) return;
      _isInitialized = true;

      final controller = ref.read(gameControllerProvider.notifier);
      final targetLevel = widget.campaignLevel;

      final restored = await controller.restoreActiveSession();
      if (!mounted) return;

      // If active session is terminal and uncommitted (e.g. recovered from crash),
      // present terminal dialog immediately for retry/continue rather than overwriting.
      final session = ref.read(gameControllerProvider);
      if (session.isTerminal && !controller.isSessionCommitted(session.sessionId)) {
        _handleSessionTerminal(session);
        return;
      }

      if (restored) {
        final currentSession = ref.read(gameControllerProvider);
        if (targetLevel != null && currentSession.levelId != targetLevel.id) {
          final result = await controller.startLevel(targetLevel);
          if (result.isRejected) {
            _handleLevelStartFailure(result);
          }
        }
      } else {
        if (targetLevel != null) {
          final result = await controller.startLevel(targetLevel);
          if (result.isRejected) {
            _handleLevelStartFailure(result);
          }
        } else {
          final session = ref.read(gameControllerProvider);
          if (session.phase == GamePhase.ready) {
            _startDefaultGame();
          }
        }
      }
    });
  }

  void _handleLevelStartFailure(LevelStartResult result) {
    if (!mounted) return;
    switch (result) {
      case LevelStartResult.uncommittedTerminalFailure:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text(
              'Failed to finalize previous session. Please retry.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            duration: Duration(seconds: 2),
          ),
        );
        final active = ref.read(gameControllerProvider);
        if (active.isTerminal) {
          _handleSessionTerminal(active);
        }
        break;

      case LevelStartResult.activeSessionConflict:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text(
              'A game is already in progress. Complete or restart it first.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
        break;

      case LevelStartResult.locked:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text(
              'This level is locked. Complete previous levels to unlock.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
        break;

      case LevelStartResult.invalidLevel:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text(
              'Invalid level configuration.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
        break;

      case LevelStartResult.initializationFailed:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text(
              'Failed to load game progress. Please restart the app.',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.of(context).pop();
        break;

      case LevelStartResult.noDailyAttempts:
        DailyPlayAdDialog.show(
          context,
          onAttemptGranted: () {
            if (widget.campaignLevel != null) {
              ref
                  .read(gameControllerProvider.notifier)
                  .startLevel(widget.campaignLevel!);
            }
          },
        );
        break;

      case LevelStartResult.started:
      case LevelStartResult.alreadyActive:
        break;
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final controller = ref.read(gameControllerProvider.notifier);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      controller.pauseGame();
    } else if (state == AppLifecycleState.resumed) {
      controller.resumeGame();
    }
  }

  void _startDefaultGame() {
    // 3x3 balanced grid using 5 distinct colors
    final board = MindGridBoard.fromTargetMatrix([
      [GridColor.crimsonRed, GridColor.cobaltBlue, GridColor.emeraldGreen],
      [GridColor.amberYellow, GridColor.amethystPurple, GridColor.crimsonRed],
      [GridColor.emeraldGreen, GridColor.amberYellow, GridColor.cobaltBlue],
    ]);

    ref.read(gameControllerProvider.notifier).startNewGame(
          board: board,
          memorizeDurationSeconds: 4,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(gameControllerProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final audio = ref.read(gameAudioServiceProvider);
    final selectedColor = ref.watch(selectedColorProvider);

    ref.listen(gamePhaseProvider, (previous, next) {
      if (next == GamePhase.memorizing ||
          next == GamePhase.completed ||
          next == GamePhase.failed) {
        ref.read(selectedColorProvider.notifier).clear();
      }

      // Smooth 3D perspective horizontal flip between Reveal (Front) and Recall (Back)
      final reduceMotion =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (next == GamePhase.recalling && previous != GamePhase.recalling) {
        if (reduceMotion) {
          _flipController.value = 1.0;
        } else {
          _flipController.forward();
        }
      } else if ((next == GamePhase.memorizing || next == GamePhase.replaying) &&
          previous == GamePhase.recalling) {
        if (reduceMotion) {
          _flipController.value = 0.0;
        } else {
          _flipController.reverse();
        }
      }
    });

    // Audio, Haptic feedback, and Terminal Dialog presentation
    ref.listen<MemorySession>(gameControllerProvider, (previous, next) {
      if (next.phase == GamePhase.completed &&
          previous?.phase != GamePhase.completed) {
        audio.triggerHeavyHaptic();
        _handleSessionTerminal(next);
      } else if (next.phase == GamePhase.failed &&
          previous?.phase != GamePhase.failed) {
        audio.triggerHeavyHaptic();
        _handleSessionTerminal(next);
      } else if (next.mistakesCount >= next.maxMistakes &&
          next.phase == GamePhase.paused &&
          previous?.phase != GamePhase.paused) {
        audio.triggerHeavyHaptic();
        _showShieldRevivalDialog();
      }
    });

    final levelResources = session.levelId != null
        ? ref.watch(levelResourceNotifierProvider(session.levelId!))
        : null;
    final availableHints = levelResources?.totalHintsAvailable ??
        (LevelResourceState.maxFreeHintsPerLevel - session.hintsUsed)
            .clamp(0, LevelResourceState.maxFreeHintsPerLevel);
    final availableReplays = levelResources?.totalReplaysAvailable ??
        (session.hasUsedReplay ? 0 : 1);

    final levelRepo = ref.watch(levelRepositoryProvider);
    final activeLevel = session.levelId != null
        ? (levelRepo.getLevelById(session.levelId!) ?? widget.campaignLevel)
        : widget.campaignLevel;
    final activeChapter = activeLevel != null
        ? levelRepo.getChapterInfo(activeLevel.chapterId)
        : null;
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    final String headerTitle;
    final String? headerChapterLabel;
    if (activeLevel != null && activeChapter != null) {
      final levelLabel = LevelDisplayFormatter.formatPaddedLevel(
        isVi: isVi,
        levelNumber: activeLevel.levelNumber,
      );
      headerChapterLabel =
          l10n.chapterTitle(activeChapter.chapterNumber).toUpperCase();
      headerTitle = '${activeChapter.title} - $levelLabel';
    } else if (session.levelId != null) {
      headerChapterLabel = null;
      headerTitle = LevelDisplayFormatter.formatTitle(
        l10n: l10n,
        level: widget.campaignLevel,
        levelId: session.levelId,
      );
    } else {
      headerChapterLabel = null;
      headerTitle = 'Mind Grid';
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: Column(
        children: [
          GameplayHeader(
            title: headerTitle,
            chapterLabel: headerChapterLabel,
            onBackPressed: () {
              audio.triggerLightHaptic();
              Navigator.of(context).pop();
            },
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  children: [
              // 1. HUD & Metrics
              GameplayHudWidget(
                session: session,
                availableHints: availableHints,
                availableReplays: availableReplays,
                onHintPressed: () async {
                  audio.triggerLightHaptic();
                  if (session.levelId == null) {
                    controller.useHint();
                    return;
                  }
                  final notifier = ref.read(
                    levelResourceNotifierProvider(session.levelId!).notifier,
                  );
                  final result = await notifier.consumeHint();
                  if (result.isConsumed) {
                    controller.useHint();
                  } else {
                    if (!context.mounted) return;
                    HintAdDialog.show(
                      context,
                      onRewardGranted: () async {
                        await notifier.addRewardedHintCredit(amount: 1);
                        controller.useHint();
                        audio.triggerLightHaptic();
                      },
                    );
                  }
                },
                onReplayPressed: () async {
                  audio.triggerMediumHaptic();
                  if (session.levelId == null) {
                    controller.triggerReplay();
                    return;
                  }
                  final notifier = ref.read(
                    levelResourceNotifierProvider(session.levelId!).notifier,
                  );
                  final result = await notifier.consumeReplay();
                  if (result == ReplayConsumeResult.consumedFree) {
                    controller.triggerReplay(allowRewarded: false);
                  } else if (result == ReplayConsumeResult.consumedRewarded) {
                    controller.triggerReplay(allowRewarded: true);
                  } else {
                    if (!context.mounted) return;
                    ReplayAdDialog.show(
                      context,
                      onRewardGranted: () async {
                        await notifier.addRewardedReplayCredit(amount: 1);
                        controller.triggerReplay(allowRewarded: true);
                        audio.triggerMediumHaptic();
                      },
                    );
                  }
                },
                onRestartPressed: () async {
                  if (_isRestarting) return;
                  _isRestarting = true;
                  try {
                    audio.triggerLightHaptic();
                    final hasEnteredColor = session.board.cells.values
                        .any((cell) => cell.playerColor != null);
                    if (!hasEnteredColor) {
                      controller.restartCurrentGame();
                      return;
                    }

                    final confirmed = await RestartConfirmDialog.show(context);
                    if (confirmed != true) {
                      return;
                    }

                    final result = await controller.processConfirmedRestart();
                    if (result == RestartAuthorizationResult.restarted) {
                      return;
                    }

                    if (!context.mounted) return;
                    await DailyPlayAdDialog.show(
                      context,
                      onAttemptGranted: () {
                        controller.restartCurrentGame();
                      },
                    );
                  } finally {
                    _isRestarting = false;
                  }
                },
              ),
              const SizedBox(height: 16),

              // Memorize Countdown Bar / Skip Button
              if (session.phase == GamePhase.memorizing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warningSurface,
                      foregroundColor: AppColors.warningText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.skip_next_rounded, size: 20),
                    label: Text('Memorizing... Tap to Start (${session.memorizeRemainingSeconds}s)'),
                    onPressed: () {
                      audio.triggerSelectionClick();
                      controller.skipMemorization();
                    },
                  ),
                ),

              // 2. Interactive MindGrid Board with 3D Flip
              Expanded(
                child: Center(
                  child: Perspective3DFlipTransition(
                    animation: _flipAnimation,
                    frontChild: MindGridBoardWidget(
                      session: session,
                      forceReveal: true,
                      onCellTap: (_) {},
                    ),
                    backChild: MindGridBoardWidget(
                      session: session,
                      forceReveal: false,
                      onCellTap: (pos) {
                        final activeColor = ref.read(selectedColorProvider);
                        if (activeColor != null) {
                          audio.triggerLightHaptic();
                          controller.applyColorToCell(pos, activeColor);
                        } else {
                          audio.triggerSelectionClick();
                          controller.selectCell(pos);
                        }
                      },
                      onColorDropped: (pos, color) {
                        audio.triggerMediumHaptic();
                        ref.read(selectedColorProvider.notifier).setColor(color);
                        controller.applyColorToCell(pos, color);
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Palette Bar with 3D Flip
              Perspective3DFlipTransition(
                animation: _flipAnimation,
                frontChild: _buildMemorizePalettePlaceholder(session),
                backChild: ColorPaletteBarWidget(
                  palette: session.activePalette,
                  isEnabled: session.canAcceptInput,
                  selectedColor: selectedColor,
                  onColorSelected: (color) {
                    audio.triggerLightHaptic();
                    final currentSelectedPos = session.selectedPosition;
                    if (currentSelectedPos != null) {
                      controller.applyColorToCell(currentSelectedPos, color);
                    }
                    ref.read(selectedColorProvider.notifier).selectColor(color);
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Helper message below palette
              Text(
                session.phase == GamePhase.memorizing
                    ? 'Memorize the color pattern before it disappears!'
                    : (selectedColor != null
                        ? 'Tap cells to paint with ${selectedColor.displayName}, or drag color'
                        : (session.selectedPosition != null
                            ? 'Choose a color from the palette below to fill the selected cell'
                            : 'Select a color from the palette, then tap cells to paint')),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemorizePalettePlaceholder(MemorySession session) {
    final isReplay = session.phase == GamePhase.replaying;
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isReplay ? Icons.replay_rounded : Icons.visibility_rounded,
            color: AppColors.accent,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(
            isReplay
                ? 'Replay peek active (${session.replayRemainingSeconds}s)'
                : 'Memorize pattern (${session.memorizeRemainingSeconds}s)',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _showShieldRevivalDialog() {
    if (!mounted || _isRevivalDialogShowing) return;
    _isRevivalDialogShowing = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ShieldRevivalDialog.show(
        context,
        onRevived: () {
          _isRevivalDialogShowing = false;
          ref.read(gameAudioServiceProvider).triggerHeavyHaptic();
          ref.read(gameControllerProvider.notifier).reviveShields();
        },
        onDeclined: () {
          _isRevivalDialogShowing = false;
          ref.read(gameControllerProvider.notifier).confirmDefeatAndCommitLoss();
        },
      );
    });
  }

  void _handleSessionTerminal(MemorySession terminalSession) {
    if (!mounted) return;
    if (_presentedTerminalSessionId == terminalSession.sessionId) return;
    _presentedTerminalSessionId = terminalSession.sessionId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (terminalSession.isCompleted) {
        _showVictoryDialog(terminalSession);
      } else if (terminalSession.isFailed) {
        _showGameOverDialog(terminalSession);
      }
    });
  }

  void _showVictoryDialog(MemorySession terminalSession) {
    final levelRepo = ref.read(levelRepositoryProvider);
    final currentLevel = terminalSession.levelId != null
        ? levelRepo.getLevelById(terminalSession.levelId!)
        : null;
    final nextLevel = terminalSession.levelId != null
        ? levelRepo.getNextLevel(terminalSession.levelId!)
        : null;
    final isFinal = terminalSession.levelId == 'c5_l20' ||
        (terminalSession.levelId != null && nextLevel == null);

    final stars = StarRatingRules.calculateStars(
      metrics: terminalSession.metrics,
      goldTimeSeconds: terminalSession.goldTimeSeconds,
      silverTimeSeconds: terminalSession.silverTimeSeconds,
    );

    bool isActionInFlight = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return VictoryDialog(
          session: terminalSession,
          earnedStars: stars,
          currentLevel: currentLevel,
          nextLevel: nextLevel,
          isFinalCampaignLevel: isFinal,
          onContinue: () async {
            if (isActionInFlight) return;
            isActionInFlight = true;
            try {
              if (nextLevel != null) {
                // Terminal commit safety: Await completion or retry of terminal commit before launching next level
                final commitSuccess = await ref
                    .read(gameControllerProvider.notifier)
                    .retryTerminalCommit(terminalSession.sessionId);
                if (!commitSuccess) {
                  // Storage write failure: Do not overwrite recoverable terminal session
                  if (mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: AppColors.surfaceElevated,
                        content: Text(
                          'Failed to save progress. Please tap Continue again.',
                          style: TextStyle(color: AppColors.textPrimary),
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                  return;
                }
                // Refresh campaign progress to guarantee unlock synchronization
                await ref.read(campaignProgressProvider.notifier).refresh();

                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                final result = await ref
                    .read(gameControllerProvider.notifier)
                    .startLevel(nextLevel);
                if (result.isRejected) {
                  _handleLevelStartFailure(result);
                }
              } else {
                // Final campaign level completed or free play; await commit or retry before returning
                final commitSuccess = await ref
                    .read(gameControllerProvider.notifier)
                    .retryTerminalCommit(terminalSession.sessionId);
                if (!commitSuccess) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: AppColors.surfaceElevated,
                        content: Text(
                          'Failed to save progress. Please tap Continue again.',
                          style: TextStyle(color: AppColors.textPrimary),
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                  return;
                }
                await ref.read(campaignProgressProvider.notifier).refresh();

                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                Navigator.of(context).pop();
              }
            } finally {
              isActionInFlight = false;
            }
          },
          onReplay: () async {
            if (isActionInFlight) return;
            isActionInFlight = true;
            try {
              // Terminal commit safety: Await completion or retry of terminal commit before restarting
              final commitSuccess = await ref
                  .read(gameControllerProvider.notifier)
                  .retryTerminalCommit(terminalSession.sessionId);
              if (!commitSuccess) {
                if (mounted) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: AppColors.surfaceElevated,
                      content: Text(
                        'Failed to save progress. Please tap Replay again.',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
                return;
              }
              await ref.read(campaignProgressProvider.notifier).refresh();

              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (currentLevel != null) {
                final result = await ref
                    .read(gameControllerProvider.notifier)
                    .startLevel(currentLevel);
                if (result.isRejected) {
                  _handleLevelStartFailure(result);
                }
              } else {
                ref.read(gameControllerProvider.notifier).restartCurrentGame();
              }
            } finally {
              isActionInFlight = false;
            }
          },
          onBack: () {
            Navigator.of(dialogContext).pop();
            if (mounted) {
              Navigator.of(context).pop();
            }
          },
        );
      },
    );
  }

  void _showGameOverDialog(MemorySession terminalSession) {
    final levelRepo = ref.read(levelRepositoryProvider);
    final currentLevel = terminalSession.levelId != null
        ? levelRepo.getLevelById(terminalSession.levelId!)
        : null;
    bool isActionInFlight = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return GameOverDialog(
          session: terminalSession,
          currentLevel: currentLevel,
          onReplay: () async {
            if (isActionInFlight) return;
            isActionInFlight = true;
            try {
              // Terminal commit safety: Await completion or retry of terminal commit before restarting
              final commitSuccess = await ref
                  .read(gameControllerProvider.notifier)
                  .retryTerminalCommit(terminalSession.sessionId);
              if (!commitSuccess) {
                if (mounted) {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: AppColors.surfaceElevated,
                      content: Text(
                        'Failed to finalize session. Please tap Retry again.',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
                return;
              }

              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (currentLevel != null) {
                final result = await ref
                    .read(gameControllerProvider.notifier)
                    .startLevel(currentLevel);
                if (result.isRejected) {
                  _handleLevelStartFailure(result);
                }
              } else {
                ref.read(gameControllerProvider.notifier).restartCurrentGame();
              }
            } finally {
              isActionInFlight = false;
            }
          },
          onBack: () {
            Navigator.of(dialogContext).pop();
            if (mounted) {
              Navigator.of(context).pop();
            }
          },
        );
      },
    );
  }
}
