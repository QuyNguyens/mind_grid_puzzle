import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/entities/puzzle_level.dart';
import '../../domain/entities/special_level_difficulty.dart';

/// Interactive tile representing a single campaign puzzle level in LevelSelectionScreen.
///
/// Visual hierarchy:
/// 1. Level number — primary visual element (zero-padded, e.g., 03)
/// 2. Difficulty indicator — unique color-coded border, tint & badge for levels 5, 10, 15, 20
/// 3. Star rating — earned gold stars for completed levels
/// 4. Completion time — actual saved best time in seconds (e.g., 45s) for completed levels
class LevelTile extends StatelessWidget {
  const LevelTile({
    super.key,
    required this.level,
    required this.bestStars,
    required this.isUnlocked,
    required this.isCompleted,
    this.isCurrent = false,
    this.bestTimeSeconds,
    this.onTap,
  });

  final PuzzleLevel level;
  final int bestStars;
  final bool isUnlocked;
  final bool isCompleted;
  final bool isCurrent;
  final int? bestTimeSeconds;
  final VoidCallback? onTap;

  // Distinct Dark-Premium palette for the four special challenge levels
  static const Color _level5Accent = Color(0xFF22D3EE); // Cyan 400 (Easy Challenge)
  static const Color _level5Badge = Color(0xFF0891B2); // Cyan 600
  static const Color _level5Surface = Color(0xFF0D2029);
  static const Color _level5SurfaceLocked = Color(0xFF0B1A22);
  static const Color _level5Text = Color(0xFFCFFAFE);

  static const Color _level10Accent = Color(0xFFFACC15); // Gold / Yellow 400 (Medium Challenge)
  static const Color _level10Badge = Color(0xFFCA8A04); // Amber-Gold 600
  static const Color _level10Surface = Color(0xFF211C0E);
  static const Color _level10SurfaceLocked = Color(0xFF1A160C);
  static const Color _level10Text = Color(0xFFFEF9C3);

  static const Color _level15Accent = Color(0xFFF97316); // Orange 500 (Hard Challenge)
  static const Color _level15Badge = Color(0xFFEA580C); // Orange 600
  static const Color _level15Surface = Color(0xFF24160E);
  static const Color _level15SurfaceLocked = Color(0xFF1B120C);
  static const Color _level15Text = Color(0xFFFFEDD5);

  static const Color _level20Accent = Color(0xFFF43F5E); // Red / Crimson 500 (Expert Challenge)
  static const Color _level20Badge = Color(0xFFE11D48); // Crimson 600
  static const Color _level20Surface = Color(0xFF231018);
  static const Color _level20SurfaceLocked = Color(0xFF1B0E14);
  static const Color _level20Text = Color(0xFFFFE4E6);

  SpecialLevelDifficulty get difficultyTier =>
      SpecialLevelDifficultyConfig.tierForLevelNumber(level.levelNumber);

  bool get isSpecialLevel => difficultyTier.isSpecial;

  Color _tierAccentColor() {
    switch (difficultyTier) {
      case SpecialLevelDifficulty.easyChallenge:
        return _level5Accent;
      case SpecialLevelDifficulty.mediumChallenge:
        return _level10Accent;
      case SpecialLevelDifficulty.hardChallenge:
        return _level15Accent;
      case SpecialLevelDifficulty.expertChallenge:
        return _level20Accent;
      case SpecialLevelDifficulty.normal:
        return AppColors.tileBorderEmerald;
    }
  }

  Color _tierBadgeFillColor() {
    switch (difficultyTier) {
      case SpecialLevelDifficulty.easyChallenge:
        return _level5Badge;
      case SpecialLevelDifficulty.mediumChallenge:
        return _level10Badge;
      case SpecialLevelDifficulty.hardChallenge:
        return _level15Badge;
      case SpecialLevelDifficulty.expertChallenge:
        return _level20Badge;
      case SpecialLevelDifficulty.normal:
        return AppColors.tileBorderEmerald;
    }
  }

  Color _tierTextColor() {
    switch (difficultyTier) {
      case SpecialLevelDifficulty.easyChallenge:
        return _level5Text;
      case SpecialLevelDifficulty.mediumChallenge:
        return _level10Text;
      case SpecialLevelDifficulty.hardChallenge:
        return _level15Text;
      case SpecialLevelDifficulty.expertChallenge:
        return _level20Text;
      case SpecialLevelDifficulty.normal:
        return AppColors.tileText;
    }
  }

  Color _tierBackgroundColor({required bool unlocked}) {
    switch (difficultyTier) {
      case SpecialLevelDifficulty.easyChallenge:
        return unlocked
            ? _level5Surface
            : _level5SurfaceLocked.withValues(alpha: 0.82);
      case SpecialLevelDifficulty.mediumChallenge:
        return unlocked
            ? _level10Surface
            : _level10SurfaceLocked.withValues(alpha: 0.82);
      case SpecialLevelDifficulty.hardChallenge:
        return unlocked
            ? _level15Surface
            : _level15SurfaceLocked.withValues(alpha: 0.82);
      case SpecialLevelDifficulty.expertChallenge:
        return unlocked
            ? _level20Surface
            : _level20SurfaceLocked.withValues(alpha: 0.82);
      case SpecialLevelDifficulty.normal:
        return unlocked
            ? AppColors.tileSurface
            : AppColors.backgroundPrimary.withValues(alpha: 0.72);
    }
  }

  IconData _tierBadgeIcon() {
    switch (difficultyTier) {
      case SpecialLevelDifficulty.easyChallenge:
        return Icons.bolt_rounded;
      case SpecialLevelDifficulty.mediumChallenge:
        return Icons.auto_awesome_rounded;
      case SpecialLevelDifficulty.hardChallenge:
        return Icons.local_fire_department_rounded;
      case SpecialLevelDifficulty.expertChallenge:
        return Icons.workspace_premium_rounded;
      case SpecialLevelDifficulty.normal:
        return Icons.circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _tierAccentColor();
    final badgeFill = _tierBadgeFillColor();
    final formattedLevelNumber = level.levelNumber.toString().padLeft(2, '0');
    final showCompletionTime =
        isCompleted && bestTimeSeconds != null && bestTimeSeconds! >= 0;

    final Color backgroundColor;
    final Color borderColor;
    final Color numberColor;
    double borderWidth = isCurrent ? 2.4 : 1.5;

    if (!isUnlocked) {
      backgroundColor = _tierBackgroundColor(unlocked: false);
      borderColor = isSpecialLevel
          ? accent.withValues(alpha: 0.42)
          : Colors.white.withValues(alpha: 0.08);
      numberColor = isSpecialLevel
          ? accent.withValues(alpha: 0.65)
          : AppColors.textMuted;
      if (isSpecialLevel) borderWidth = 1.6;
    } else if (isCurrent) {
      backgroundColor = _tierBackgroundColor(unlocked: true);
      borderColor = isSpecialLevel ? accent : AppColors.tileCurrentHighlight;
      numberColor = isSpecialLevel ? accent : AppColors.tileCurrentHighlight;
      borderWidth = 2.4;
    } else if (isCompleted) {
      backgroundColor = _tierBackgroundColor(unlocked: true);
      borderColor = isSpecialLevel ? accent : AppColors.tileBorderEmerald;
      numberColor = isSpecialLevel ? _tierTextColor() : AppColors.tileText;
      if (isSpecialLevel) borderWidth = 1.85;
    } else {
      backgroundColor = _tierBackgroundColor(unlocked: true);
      borderColor = isSpecialLevel
          ? accent.withValues(alpha: 0.85)
          : AppColors.tileBorderEmerald.withValues(alpha: 0.65);
      numberColor = isSpecialLevel ? _tierTextColor() : AppColors.tileText;
      if (isSpecialLevel) borderWidth = 1.7;
    }

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: borderWidth,
        ),
        boxShadow: isUnlocked
            ? [
                BoxShadow(
                  color: isCurrent
                      ? (isSpecialLevel
                              ? accent
                              : AppColors.tileCurrentHighlight)
                          .withValues(alpha: 0.36)
                      : (isSpecialLevel
                          ? accent.withValues(alpha: 0.24)
                          : AppColors.tileBorderEmerald.withValues(alpha: 0.14)),
                  blurRadius: isCurrent ? 9 : (isSpecialLevel ? 7 : 4),
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: isUnlocked ? onTap : null,
                child: Center(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isUnlocked) ...[
                            Icon(
                              Icons.lock_rounded,
                              size: 18,
                              color: isSpecialLevel
                                  ? accent.withValues(alpha: 0.55)
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formattedLevelNumber,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isSpecialLevel
                                    ? FontWeight.w800
                                    : FontWeight.bold,
                                color: numberColor,
                                height: 1.1,
                              ),
                            ),
                          ] else ...[
                            // 1. Primary visual element: Level number
                            Text(
                              formattedLevelNumber,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: isSpecialLevel
                                    ? FontWeight.w800
                                    : FontWeight.bold,
                                color: numberColor,
                                height: 1.05,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 3.5),

                            // 3. Star rating row
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(3, (starIdx) {
                                final hasStar =
                                    isCompleted && starIdx < bestStars;
                                return Icon(
                                  hasStar
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 12.5,
                                  color: hasStar
                                      ? const Color(0xFFFBBF24)
                                      : Colors.white.withValues(alpha: 0.16),
                                );
                              }),
                            ),

                            // 4. Completion time in seconds (completed levels with saved time only)
                            if (showCompletionTime) ...[
                              const SizedBox(height: 3),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 10.5,
                                    color: isSpecialLevel
                                        ? accent.withValues(alpha: 0.85)
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 2.5),
                                  Text(
                                    '${bestTimeSeconds}s',
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: isSpecialLevel
                                          ? _tierTextColor()
                                              .withValues(alpha: 0.88)
                                          : const Color(0xFFCBD5E1),
                                      height: 1.05,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 2. Unique difficulty indicator badge (Levels 5, 10, 15, 20)
          if (isSpecialLevel)
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isUnlocked
                      ? badgeFill
                      : badgeFill.withValues(alpha: 0.45),
                  border: Border.all(
                    color: isUnlocked
                        ? accent.withValues(alpha: 0.9)
                        : AppColors.tileSurface,
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isUnlocked
                          ? accent.withValues(alpha: 0.4)
                          : Colors.black.withValues(alpha: 0.4),
                      blurRadius: isUnlocked ? 5 : 3,
                    ),
                  ],
                ),
                child: Icon(
                  _tierBadgeIcon(),
                  size: 11.5,
                  color: isUnlocked
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
