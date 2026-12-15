import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../campaign/domain/entities/puzzle_level.dart';
import '../../../campaign/presentation/formatters/level_display_formatter.dart';
import '../../domain/entities/memory_session.dart';

/// Game Over Dialog presented when the player exceeds the 3-mistake limit.
/// Displays failure reason, level details, and provides options to retry or exit.
class GameOverDialog extends StatelessWidget {
  const GameOverDialog({
    super.key,
    required this.session,
    this.currentLevel,
    required this.onReplay,
    this.onBack,
  });

  final MemorySession session;
  final PuzzleLevel? currentLevel;
  final VoidCallback onReplay;
  final VoidCallback? onBack;

  String _formatTime(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: AppColors.error.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      elevation: 20,
      backgroundColor: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Defeat Alert Badge
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.errorSurface,
                border: Border.all(color: AppColors.error, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.error.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.heart_broken_rounded,
                color: AppColors.errorText,
                size: 42,
              ),
            ),
            const SizedBox(height: 16),

            // 2. Title
            Text(
              l10n.gameOverTitle,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),

            // 3. Subtitle / Feedback
            Text(
              l10n.gameOverSubtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),

            // 4. Level & Mistake Details Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceDark,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderHairline),
              ),
              child: Column(
                children: [
                  // Level and Board Size
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        session.levelId != null
                            ? LevelDisplayFormatter.formatTitle(
                                l10n: l10n,
                                level: currentLevel,
                                levelId: session.levelId,
                              )
                            : (Localizations.localeOf(context).languageCode == 'vi'
                                ? 'Chơi tự do'
                                : 'Free Play'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (currentLevel != null)
                        Text(
                          '${currentLevel!.rows}×${currentLevel!.columns} Grid',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.borderHairline),
                  const SizedBox(height: 10),

                  // Mistakes Consumed Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Mistakes Incurred:',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Row(
                        children: List.generate(3, (index) {
                          return const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Elapsed Time
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Time Played:',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        _formatTime(session.elapsedSeconds),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // 5. Action Buttons
            // Primary Action: Retry / Replay Level
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: Text(
                  l10n.buttonRetry,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: onReplay,
              ),
            ),
            const SizedBox(height: 10),

            // Secondary Action: Back to Menu
            if (onBack != null)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(
                    l10n.buttonBack,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onPressed: onBack,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
