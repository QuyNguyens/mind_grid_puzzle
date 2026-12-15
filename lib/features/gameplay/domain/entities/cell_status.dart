/// Status of an individual grid cell during the reconstruction phase.
enum CellStatus {
  /// Cell is empty and waiting for player color assignment.
  empty,

  /// Player assigned an incorrect color; cell remains unlocked.
  incorrect,

  /// Player correctly identified the target color; cell is permanently locked.
  lockedCorrect,
}
