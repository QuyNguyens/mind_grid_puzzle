import '../entities/campaign_progress.dart';

/// Contract for accessing and updating persisted campaign progress.
abstract class CampaignProgressRepository {
  Future<CampaignProgress> getProgress();

  Future<CampaignProgress> recordLevelCompletion({
    required String levelId,
    required int earnedStars,
    required int elapsedSeconds,
  });

  Future<CampaignProgress> unlockLevel(String levelId);

  Future<void> resetProgress();
}
