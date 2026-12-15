/// Foundational domain definitions for MindGrid Campaign Mode.
///
/// Design constraints for future phases:
/// - 5 chapters × 20 fixed levels (100 levels total).
/// - Linear level unlocking progression.
/// - Star awards evaluated using mistakes count and total elapsed time.
enum CampaignChapterId {
  chapter1(1),
  chapter2(2),
  chapter3(3),
  chapter4(4),
  chapter5(5);

  const CampaignChapterId(this.number);
  final int number;
}
