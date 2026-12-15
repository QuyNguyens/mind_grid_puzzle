/// Foundational domain definitions for MindGrid Endless Mode.
///
/// Design constraints for future phases:
/// - Procedural pattern generation.
/// - Progressive difficulty scaling with grid sizes up to 6x6.
/// - High score and time records.
class EndlessModeSummary {
  const EndlessModeSummary({
    required this.maxGridDimension,
    required this.minGridDimension,
  });

  final int maxGridDimension;
  final int minGridDimension;

  static const defaultSettings = EndlessModeSummary(
    minGridDimension: 2,
    maxGridDimension: 6,
  );
}
