import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/entities/game_phase.dart';
import '../../domain/entities/memory_session.dart';

/// Top HUD presenting game status, live timer countdown, mistakes count, and action buttons.
class GameplayHudWidget extends StatelessWidget {
  const GameplayHudWidget({
    super.key,
    required this.session,
    required this.onHintPressed,
    required this.onReplayPressed,
    required this.onRestartPressed,
    required this.availableHints,
    required this.availableReplays,
  });

  final MemorySession session;
  final VoidCallback onHintPressed;
  final VoidCallback onReplayPressed;
  final VoidCallback onRestartPressed;
  final int availableHints;
  final int availableReplays;

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final displayHints = availableHints.clamp(0, 999);
    final displayReplays = availableReplays.clamp(0, 999);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        children: [
          // Row 1: Phase and Timing status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPhaseBadge(context, l10n),
              Row(
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTime(session.elapsedSeconds),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Row 2: Mistakes tracker and Action buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Mistakes indicator
              Row(
                children: List.generate(session.maxMistakes, (index) {
                  final isConsumed = index < session.mistakesCount;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      isConsumed
                          ? Icons.close_rounded
                          : Icons.shield_rounded,
                      size: 20,
                      color: isConsumed ? AppColors.error : AppColors.accent,
                    ),
                  );
                }),
              ),

              // Action buttons (View, Hint, Restart)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // View Button (3s peek)
                  _buildHudActionButton(
                    icon: Icons.visibility_rounded,
                    label: 'View ($displayReplays)',
                    color: AppColors.replay,
                    isEnabled: session.canAcceptInput,
                    tooltip: l10n.actionPeekPattern,
                    onTap: onReplayPressed,
                  ),
                  const SizedBox(width: 6),

                  // Hint Button
                  _buildHudActionButton(
                    icon: Icons.lightbulb_rounded,
                    label: 'Hint ($displayHints)',
                    color: AppColors.hints,
                    isEnabled: session.canAcceptInput,
                    tooltip: 'Hint',
                    onTap: onHintPressed,
                  ),
                  const SizedBox(width: 4),

                  // Restart Button
                  IconButton(
                    tooltip: l10n.buttonRestart,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.all(6),
                    constraints:
                        const BoxConstraints(minWidth: 36, minHeight: 36),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    onPressed: onRestartPressed,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseBadge(BuildContext context, AppLocalizations l10n) {
    String text;
    Color color;

    switch (session.phase) {
      case GamePhase.ready:
        text = 'Ready';
        color = AppColors.textSecondary;
        break;
      case GamePhase.memorizing:
        text = '${l10n.phaseMemorize} (${session.memorizeRemainingSeconds}s)';
        color = AppColors.warning;
        break;
      case GamePhase.recalling:
        text = l10n.phaseReconstruct;
        color = AppColors.accent;
        break;
      case GamePhase.replaying:
        text = 'Replay (${session.replayRemainingSeconds}s)';
        color = AppColors.replay;
        break;
      case GamePhase.evaluating:
        text = 'Evaluating...';
        color = AppColors.accent;
        break;
      case GamePhase.completed:
        text = l10n.victoryTitle;
        color = AppColors.success;
        break;
      case GamePhase.failed:
        text = l10n.gameOverTitle;
        color = AppColors.error;
        break;
      case GamePhase.paused:
        text = 'Paused';
        color = AppColors.textMuted;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildHudActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required bool isEnabled,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final effectiveColor = isEnabled ? color : AppColors.textMuted;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: isEnabled
                  ? color.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isEnabled
                    ? color.withValues(alpha: 0.35)
                    : AppColors.borderHairline,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: effectiveColor,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: effectiveColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
