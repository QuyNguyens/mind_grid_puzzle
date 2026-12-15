import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../campaign/domain/entities/puzzle_level.dart';
import '../../../campaign/presentation/formatters/level_display_formatter.dart';
import '../../domain/entities/memory_session.dart';

/// Victory Dialog presented upon successful level completion.
/// Displays earned star rating, elapsed time against calibrated thresholds,
/// and options to proceed to the next level or replay.
class VictoryDialog extends StatelessWidget {
  const VictoryDialog({
    super.key,
    required this.session,
    required this.earnedStars,
    this.currentLevel,
    this.nextLevel,
    this.isFinalCampaignLevel = false,
    required this.onContinue,
    required this.onReplay,
    this.onBack,
  });

  final MemorySession session;
  final int earnedStars;
  final PuzzleLevel? currentLevel;
  final PuzzleLevel? nextLevel;
  final bool isFinalCampaignLevel;
  final VoidCallback onContinue;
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
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: AppColors.success.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      elevation: 20,
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 280,
          maxWidth: 440,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Victory Trophy Badge
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.successSurface,
                border: Border.all(color: AppColors.success, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.success.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                color: AppColors.successText,
                size: 42,
              ),
            ),
            const SizedBox(height: 16),

            // 2. Title & Celebration
            Text(
              isFinalCampaignLevel
                  ? 'Campaign Conquered!'
                  : l10n.victoryTitle,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),

            // 3. Level Title
            Text(
              session.levelId != null
                  ? LevelDisplayFormatter.formatTitle(
                      l10n: l10n,
                      level: currentLevel,
                      levelId: session.levelId,
                    )
                  : (Localizations.localeOf(context).languageCode == 'vi'
                      ? 'Hoàn thành ván chơi'
                      : 'Puzzle Completed'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),

            // 4. Three-Star Rating Display
            _buildStarRatingRow(),
            const SizedBox(height: 20),

            // 5. Completion Stats Card
            _buildStatsCard(l10n),
            const SizedBox(height: 18),

            // 6. Next Level or Final Completion Note
            if (isFinalCampaignLevel)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Mastery Achieved! All 100 Mind Grid puzzles solved.',
                  style: TextStyle(
                    color: AppColors.warningText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else if (nextLevel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${Localizations.localeOf(context).languageCode == 'vi' ? 'Tiếp theo' : 'Next'}: ${LevelDisplayFormatter.formatTitle(l10n: l10n, level: nextLevel)}',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

            // 7. Action Buttons
            // Primary Action: Next Level / Finish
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
                icon: Icon(
                  isFinalCampaignLevel
                      ? Icons.check_circle_outline_rounded
                      : Icons.arrow_forward_rounded,
                  size: 20,
                ),
                label: Text(
                  isFinalCampaignLevel
                      ? l10n.buttonClose
                      : l10n.buttonNextLevel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: onContinue,
              ),
            ),
            const SizedBox(height: 10),

            // Secondary Action: Replay
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.replay_rounded, size: 18),
                label: Text(
                  l10n.buttonReplay,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: onReplay,
              ),
            ),

            // Tertiary Action: Back (if callback provided)
            if (onBack != null) ...[
              const SizedBox(height: 4),
              TextButton(
                onPressed: onBack,
                child: Text(
                  l10n.buttonBack,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

  Widget _buildStarRatingRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildStar(index: 1, size: 38, isFilled: earnedStars >= 1),
        const SizedBox(width: 8),
        _buildStar(index: 2, size: 50, isFilled: earnedStars >= 2),
        const SizedBox(width: 8),
        _buildStar(index: 3, size: 38, isFilled: earnedStars >= 3),
      ],
    );
  }

  Widget _buildStar({
    required int index,
    required double size,
    required bool isFilled,
  }) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: isFilled
            ? [
                BoxShadow(
                  color: AppColors.warning.withValues(alpha: 0.45),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Icon(
        isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
        size: size,
        color: isFilled ? AppColors.warning : AppColors.surfaceElevated,
      ),
    );
  }

  Widget _buildStatsCard(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Column(
        children: [
          // Time & Target thresholds
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatTime(session.elapsedSeconds),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Gold: ≤${session.goldTimeSeconds}s • Silver: ≤${session.silverTimeSeconds}s',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.borderHairline),
          const SizedBox(height: 8),

          // Mistakes & Assists
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mistakes: ${session.mistakesCount}/3',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: session.mistakesCount == 0
                      ? AppColors.successText
                      : AppColors.warningText,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  session.hasUsedHint || session.hasUsedReplay
                      ? 'Assists: ${session.hintsUsed} Hint${session.hasUsedReplay ? ', Replay' : ''}'
                      : 'Clean Run (No Assists)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
