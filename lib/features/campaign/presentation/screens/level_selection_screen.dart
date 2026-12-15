import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/game_audio_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../resources/application/resource_providers.dart';
import '../../../resources/domain/entities/daily_play_state.dart';
import '../../../resources/presentation/dialogs/daily_play_ad_dialog.dart';
import '../../application/campaign_providers.dart';
import '../../domain/entities/chapter_info.dart';
import '../navigation/campaign_navigator.dart';
import '../widgets/game_background_widget.dart';
import '../widgets/level_tile.dart';

/// Screen presenting the 20 handcrafted levels for a specific campaign chapter.
/// Redesigned to closely follow Graph Coloring's LevelSelectionScreen layout:
/// - Multi-line responsive header (Back, Chapter title & subtitle, Home, Plays pill)
/// - Compact Chapter Summary strip (Completed count + Stars earned)
/// - Responsive 4-column square (1:1) dark-node level grid with visual difficulty indicators on 5, 10, 15, 20
class LevelSelectionScreen extends ConsumerWidget {
  const LevelSelectionScreen({
    super.key,
    required this.chapter,
  });

  final ChapterInfo chapter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';
    final campaignProgressAsync = ref.watch(campaignProgressProvider);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final dailyPlayState = ref.watch(dailyPlayNotifierProvider);
    final levels = levelRepo.getLevelsByChapter(chapter.chapterId);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.backgroundPrimary,
        body: Column(
          children: [
            // Responsive multi-line header matching Graph Coloring's LevelSelectionScreen
            Material(
              color: AppColors.backgroundPrimary,
              child: SafeArea(
                bottom: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Container(
                      constraints:
                          const BoxConstraints(minHeight: kToolbarHeight),
                      padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Back button
                          IconButton(
                            tooltip: l10n.buttonBack,
                            style: const ButtonStyle(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            padding: const EdgeInsets.all(8),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white70,
                              size: 20,
                            ),
                            onPressed: () {
                              ref
                                  .read(gameAudioServiceProvider)
                                  .triggerLightHaptic();
                              Navigator.of(context).pop();
                            },
                          ),
                          const SizedBox(width: 2),

                          // Multi-line Chapter title (no ellipsis) + level count subtitle
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${l10n.chapterTitle(chapter.chapterNumber)}: ${chapter.title}',
                                  softWrap: true,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isVi
                                      ? 'Màn 1 – ${levels.length}'
                                      : 'Levels 1–${levels.length}',
                                  softWrap: true,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.normal,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Home shortcut button
                          IconButton(
                            tooltip: isVi ? 'Trang chủ' : 'Home',
                            style: const ButtonStyle(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            padding: const EdgeInsets.all(6),
                            icon: const Icon(
                              Icons.home_rounded,
                              color: Colors.white70,
                              size: 22,
                            ),
                            onPressed: () =>
                                CampaignNavigator.returnToHome(context, ref),
                          ),
                          const SizedBox(width: 2),

                          // Remaining Plays pill (tappable to open DailyPlayAdDialog)
                          GestureDetector(
                            onTap: () {
                              ref
                                  .read(gameAudioServiceProvider)
                                  .triggerLightHaptic();
                              DailyPlayAdDialog.show(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    dailyPlayState.totalAttemptsRemaining > 0
                                        ? const Color(0xFF2E1065)
                                            .withValues(alpha: 0.75)
                                        : const Color(0xFF7F1D1D)
                                            .withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: dailyPlayState.totalAttemptsRemaining >
                                          0
                                      ? AppColors.replay.withValues(alpha: 0.5)
                                      : AppColors.error.withValues(alpha: 0.55),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    size: 17,
                                    color: dailyPlayState
                                                .totalAttemptsRemaining >
                                            0
                                        ? const Color(0xFFC084FC)
                                        : const Color(0xFFF87171),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${dailyPlayState.totalAttemptsRemaining}/${DailyPlayState.defaultDailyFreeAttempts}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: dailyPlayState
                                                  .totalAttemptsRemaining >
                                              0
                                          ? const Color(0xFFE9D5FF)
                                          : const Color(0xFFFECACA),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Body with ambient Midnight Slate background
            Expanded(
              child: GameBackgroundWidget(
                child: campaignProgressAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  ),
                  error: (err, stack) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        isVi
                            ? 'Không thể tải danh sách màn chơi: $err'
                            : 'Error loading levels: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  ),
                  data: (campaignProgress) {
                    int completedCount = 0;
                    int chapterStars = 0;

                    for (final lvl in levels) {
                      final progress =
                          campaignProgress.getLevelProgress(lvl.id);
                      if (progress.isCompleted) {
                        completedCount++;
                      }
                      chapterStars += progress.bestStars;
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final screenWidth = constraints.maxWidth;
                        final isNarrow = screenWidth < 360;
                        final double horizontalPadding =
                            isNarrow ? 12.0 : 16.0;
                        final double gridSpacing = isNarrow ? 10.0 : 12.0;

                        final content = Column(
                          children: [
                            // Chapter Summary Bar (Matches Graph Coloring's compact stats bar)
                            Container(
                              width: double.infinity,
                              margin: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                12,
                                horizontalPadding,
                                8,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: AppColors.borderSubtle),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 20,
                                            color: Color(0xFF34D399),
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            isVi
                                                ? 'Hoàn thành: $completedCount/${levels.length}'
                                                : 'Completed: $completedCount/${levels.length}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFFD1FAE5),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 20,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    color: AppColors.border,
                                  ),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 20,
                                            color: Color(0xFFFBBF24),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            isVi
                                                ? 'Sao: $chapterStars/${levels.length * 3}'
                                                : 'Stars: $chapterStars/${levels.length * 3}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFFFEF3C7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // 20-Level Grid (4 square 1:1 tiles per row × 5 rows)
                            Expanded(
                              child: GridView.builder(
                                physics: const BouncingScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  12,
                                  horizontalPadding,
                                  24,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  mainAxisSpacing: gridSpacing,
                                  crossAxisSpacing: gridSpacing,
                                  childAspectRatio: 1.0,
                                ),
                                itemCount: levels.length,
                                itemBuilder: (context, index) {
                                  final level = levels[index];
                                  final progress = campaignProgress
                                      .getLevelProgress(level.id);
                                  final isCurrent =
                                      campaignProgress.highestUnlockedLevelId ==
                                              level.id &&
                                          !progress.isCompleted;

                                  return LevelTile(
                                    level: level,
                                    bestStars: progress.bestStars,
                                    isUnlocked: progress.isUnlocked,
                                    isCompleted: progress.isCompleted,
                                    isCurrent: isCurrent,
                                    bestTimeSeconds: progress.bestTimeSeconds,
                                    onTap: () => CampaignNavigator.openLevel(
                                      context,
                                      ref,
                                      level: level,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        );

                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: content,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
