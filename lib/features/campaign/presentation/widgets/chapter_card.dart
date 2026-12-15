import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/entities/chapter_info.dart';

/// Card representing a single campaign chapter on the primary Home screen.
/// Closely follows Graph Coloring's ChapterCard visual hierarchy with distinct
/// polished states for current, completed, unlocked, and locked chapters.
class ChapterCard extends StatelessWidget {
  const ChapterCard({
    super.key,
    required this.chapter,
    required this.completedLevels,
    required this.totalStars,
    required this.isUnlocked,
    this.isCurrent = false,
    required this.onTap,
  });

  final ChapterInfo chapter;
  final int completedLevels;
  final int totalStars;
  final bool isUnlocked;
  final bool isCurrent;
  final VoidCallback onTap;

  static const int maxStarsPerChapter = 60; // 20 levels * 3 stars

  IconData _chapterIcon() {
    switch (chapter.chapterNumber) {
      case 1:
        return Icons.grid_view_rounded;
      case 2:
        return Icons.auto_awesome_mosaic_rounded;
      case 3:
        return Icons.palette_rounded;
      case 4:
        return Icons.hub_rounded;
      case 5:
        return Icons.workspace_premium_rounded;
      default:
        return Icons.grid_on_rounded;
    }
  }

  String _localizedDescription(bool isVi) {
    if (!isVi) return chapter.description;
    switch (chapter.chapterNumber) {
      case 1:
        return 'Lưới 2×2 & 3×3 nền tảng. Làm chủ màu sắc cơ bản và phản xạ ghi nhớ.';
      case 2:
        return 'Bảng 3×3 và 4×4 mở rộng. Thêm màu sắc mới và bố cục không gian đa dạng.';
      case 3:
        return 'Lưới 4×4 dày đặc với 4–5 màu. Đòi hỏi khả năng quan sát và ghi nhớ có hệ thống.';
      case 4:
        return 'Thử thách lưới 4×4 và 5×5 với 5–6 màu cùng thời gian ghi nhớ ngắn hơn.';
      case 5:
        return 'Đỉnh cao lưới 5×5 và 6×6 lên tới 7 màu. Chinh phục trí nhớ thị giác tối đa.';
      default:
        return chapter.description;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';
    final isCompleted = isUnlocked && completedLevels >= chapter.totalLevels;
    final progressFraction =
        (completedLevels / chapter.totalLevels).clamp(0.0, 1.0);

    final Color cardBorderColor;
    final double cardBorderWidth;
    final List<BoxShadow>? cardShadows;

    if (!isUnlocked) {
      cardBorderColor = Colors.white.withValues(alpha: 0.05);
      cardBorderWidth = 1.1;
      cardShadows = null;
    } else if (isCompleted) {
      cardBorderColor = AppColors.success.withValues(alpha: 0.5);
      cardBorderWidth = 1.3;
      cardShadows = [
        BoxShadow(
          color: AppColors.success.withValues(alpha: 0.1),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];
    } else if (isCurrent) {
      cardBorderColor = AppColors.accent.withValues(alpha: 0.48);
      cardBorderWidth = 1.4;
      cardShadows = [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: 0.12),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
    } else {
      cardBorderColor = AppColors.borderSubtle;
      cardBorderWidth = 1.2;
      cardShadows = [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ];
    }

    final Color accentColor = !isUnlocked
        ? AppColors.textMuted
        : (isCompleted ? AppColors.successText : AppColors.accent);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: isUnlocked
            ? AppColors.surface
            : const Color(0xFF131D33).withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cardBorderColor,
          width: cardBorderWidth,
        ),
        boxShadow: cardShadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Chapter Icon + Chapter Badge + Title + Trailing State Indicator
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Chapter theme icon decoration
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isUnlocked
                            ? accentColor.withValues(alpha: 0.14)
                            : Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isUnlocked
                              ? accentColor.withValues(alpha: 0.32)
                              : Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Icon(
                        _chapterIcon(),
                        size: 20,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Chapter Number Badge + Chapter Name
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isUnlocked
                                      ? const Color(0xFF0F172A)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(
                                    color: isUnlocked
                                        ? accentColor.withValues(alpha: 0.35)
                                        : Colors.white.withValues(alpha: 0.06),
                                  ),
                                ),
                                child: Text(
                                  l10n
                                      .chapterTitle(chapter.chapterNumber)
                                      .toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: accentColor,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              if (isCurrent && !isCompleted)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.accent.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isVi ? 'HIỆN TẠI' : 'CURRENT',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accent,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                )
                              else if (isCompleted)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.successSurface
                                        .withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isVi ? 'HOÀN THÀNH' : 'COMPLETED',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.successText,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            chapter.title,
                            maxLines: 2,
                            softWrap: true,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isUnlocked
                                  ? Colors.white
                                  : AppColors.textMuted,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Trailing state icon
                    if (!isUnlocked)
                      const Icon(
                        Icons.lock_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      )
                    else if (isCompleted)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.successText,
                        size: 22,
                      )
                    else
                      Icon(
                        Icons.chevron_right_rounded,
                        color: accentColor,
                        size: 24,
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // Chapter Description
                Text(
                  _localizedDescription(isVi),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isUnlocked
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                    height: 1.32,
                  ),
                ),
                const SizedBox(height: 14),

                // Progress bar + Stats (Unlocked) OR Unlock requirement (Locked)
                if (isUnlocked) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progressFraction,
                      backgroundColor: const Color(0xFF0F172A),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isCompleted ? AppColors.success : AppColors.accent,
                      ),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          isVi
                              ? 'Màn chơi: $completedLevels/${chapter.totalLevels}'
                              : 'Levels: $completedLevels/${chapter.totalLevels}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 17,
                            color: Color(0xFFFBBF24),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$totalStars/$maxStarsPerChapter',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFEF3C7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isVi
                              ? 'Hoàn thành Chương ${chapter.chapterNumber - 1} để mở khóa'
                              : 'Complete Chapter ${chapter.chapterNumber - 1} to unlock',
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
