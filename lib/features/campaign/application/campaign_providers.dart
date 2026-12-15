import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../settings/application/locale_notifier.dart';
import '../data/datasources/campaign_progress_local_datasource.dart';
import '../data/repositories/campaign_progress_repository_impl.dart';
import '../data/repositories/level_repository_impl.dart';
import '../domain/entities/campaign_progress.dart';
import '../domain/repositories/campaign_progress_repository.dart';
import '../domain/repositories/level_repository.dart';

/// Provider for LevelRepository exposing campaign levels and chapter definitions.
final levelRepositoryProvider = Provider<LevelRepository>((ref) {
  return LevelRepositoryImpl();
});

/// Provider for CampaignProgressLocalDataSource.
final campaignProgressLocalDataSourceProvider =
    Provider<CampaignProgressLocalDataSource>((ref) {
  try {
    final prefs = ref.watch(sharedPreferencesProvider);
    return CampaignProgressLocalDataSourceImpl(preferences: prefs);
  } catch (_) {
    return CampaignProgressLocalDataSourceImpl();
  }
});

/// Provider for CampaignProgressRepository.
final campaignProgressRepositoryProvider =
    Provider<CampaignProgressRepository>((ref) {
  final dataSource = ref.watch(campaignProgressLocalDataSourceProvider);
  return CampaignProgressRepositoryImpl(localDataSource: dataSource);
});

/// Notifier providing reactive access to campaign progress.
class CampaignProgressNotifier extends AsyncNotifier<CampaignProgress> {
  @override
  Future<CampaignProgress> build() async {
    final repo = ref.watch(campaignProgressRepositoryProvider);
    return repo.getProgress();
  }

  /// Refreshes state from repository.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(campaignProgressRepositoryProvider);
      return repo.getProgress();
    });
  }

  /// Records completed level with earned stars and elapsed seconds.
  Future<void> completeLevel({
    required String levelId,
    required int earnedStars,
    required int elapsedSeconds,
  }) async {
    final repo = ref.read(campaignProgressRepositoryProvider);
    final updated = await repo.recordLevelCompletion(
      levelId: levelId,
      earnedStars: earnedStars,
      elapsedSeconds: elapsedSeconds,
    );
    state = AsyncValue.data(updated);
  }
}

/// Provider for reactive CampaignProgress state.
final campaignProgressProvider =
    AsyncNotifierProvider<CampaignProgressNotifier, CampaignProgress>(
  CampaignProgressNotifier.new,
);
