import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/game_audio_service.dart';
import '../../../../theme/app_theme.dart';
import '../../../gameplay/application/game_providers.dart';
import '../../../gameplay/presentation/screens/gameplay_screen.dart';
import '../../../resources/application/resource_providers.dart';
import '../../../resources/presentation/dialogs/daily_play_ad_dialog.dart';
import '../../application/campaign_providers.dart';
import '../../domain/entities/campaign_foundation.dart';
import '../../domain/entities/chapter_info.dart';
import '../../domain/entities/puzzle_level.dart';
import '../screens/level_selection_screen.dart';

/// Centralized, robust navigation handler for Campaign Mode.
///
/// Guarantees:
/// 1. Consistent navigation mechanism across all Campaign entry points.
/// 2. Protection against duplicate route pushes via time-based debouncing.
/// 3. Tactile haptic feedback on navigation triggers.
/// 4. Strict unlock enforcement with user-friendly SnackBar feedback on locked chapters.
/// 5. Immediate campaign progress synchronization on returning from any child screen.
/// 6. Graceful handling of invalid chapter or level destinations.
class CampaignNavigator {
  const CampaignNavigator._();

  static DateTime _lastNavigatedTime = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _debounceDuration = Duration(milliseconds: 450);

  /// Validates whether a new navigation push is permitted.
  /// Prevents rapid double taps or simultaneous multi-touches from pushing duplicate routes.
  static bool _canNavigate() {
    final now = DateTime.now();
    if (now.difference(_lastNavigatedTime) < _debounceDuration) {
      return false;
    }
    _lastNavigatedTime = now;
    return true;
  }

  /// Returns directly to the primary Home (Chapter Selection) screen.
  static void returnToHome(BuildContext context, WidgetRef ref) {
    ref.read(gameAudioServiceProvider).triggerLightHaptic();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Opens the Level Selection Screen (Chapter Detail) for a specific chapter.
  ///
  /// Enforces unlock conditions:
  /// - If [isUnlocked] is true: pushes [LevelSelectionScreen].
  /// - If [isUnlocked] is false: displays an informative SnackBar without navigating.
  static Future<void> openChapterDetail(
    BuildContext context,
    WidgetRef ref, {
    required ChapterInfo chapter,
    required bool isUnlocked,
  }) async {
    if (!_canNavigate()) return;

    ref.read(gameAudioServiceProvider).triggerLightHaptic();
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    if (!isUnlocked) {
      final prevChapter =
          chapter.chapterNumber > 1 ? chapter.chapterNumber - 1 : 1;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(
            isVi
                ? 'Hoàn thành Chương $prevChapter để mở khóa chương này.'
                : 'Complete Chapter $prevChapter to unlock this chapter.',
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Verify chapter validity and presence of levels
    final levels = ref
        .read(levelRepositoryProvider)
        .getLevelsByChapter(chapter.chapterId);
    if (levels.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(
            isVi
                ? 'Các màn chơi của chương này hiện chưa khả dụng.'
                : 'Chapter levels are currently unavailable.',
            style: const TextStyle(color: AppColors.error),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LevelSelectionScreen(chapter: chapter),
      ),
    );
    if (context.mounted) {
      ref.read(campaignProgressProvider.notifier).refresh();
      ref.read(dailyPlayNotifierProvider.notifier).refresh();
      ref.invalidate(hasSavedActiveSessionProvider);
    }
  }

  /// Opens the Level Selection Screen by chapter enum identifier.
  /// Handles missing or invalid chapter identifiers gracefully.
  static Future<void> openChapterById(
    BuildContext context,
    WidgetRef ref, {
    required CampaignChapterId chapterId,
  }) async {
    final levelRepo = ref.read(levelRepositoryProvider);
    final chapter = levelRepo.getChapterInfo(chapterId);
    if (chapter == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(
            'Invalid chapter requested.',
            style: TextStyle(color: AppColors.error),
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final campaignProgressAsync = ref.read(campaignProgressProvider);
    final isUnlocked = campaignProgressAsync.value
            ?.isLevelUnlocked(chapter.firstLevelId) ??
        (chapter.chapterNumber == 1);

    await openChapterDetail(
      context,
      ref,
      chapter: chapter,
      isUnlocked: isUnlocked,
    );
  }

  /// Opens the Gameplay Screen for a specific campaign level.
  ///
  /// Used by:
  /// - Home Screen Continue Playing quick action
  /// - LevelSelectionScreen [LevelTile] widgets
  static Future<void> openLevel(
    BuildContext context,
    WidgetRef ref, {
    required PuzzleLevel level,
  }) async {
    if (!_canNavigate()) return;

    ref.read(gameAudioServiceProvider).triggerLightHaptic();

    // Check daily play attempts before entering a level
    final remainingAttempts =
        await ref.read(dailyPlayRepositoryProvider).getRemainingAttempts();
    if (remainingAttempts <= 0) {
      if (!context.mounted) return;
      DailyPlayAdDialog.show(
        context,
        onAttemptGranted: () {
          if (context.mounted) {
            openLevel(context, ref, level: level);
          }
        },
      );
      return;
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameplayScreen(campaignLevel: level),
      ),
    );
    if (context.mounted) {
      ref.read(campaignProgressProvider.notifier).refresh();
      ref.read(dailyPlayNotifierProvider.notifier).refresh();
      ref.invalidate(hasSavedActiveSessionProvider);
    }
  }
}
