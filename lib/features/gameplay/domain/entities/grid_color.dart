/// Typed color enum for MindGrid memory cells.
/// Pure Dart domain model with zero Flutter UI dependencies.
enum GridColor {
  crimsonRed('RED', 'Crimson Red'),
  cobaltBlue('BLUE', 'Cobalt Blue'),
  emeraldGreen('GREEN', 'Emerald Green'),
  amberYellow('YELLOW', 'Amber Yellow'),
  amethystPurple('PURPLE', 'Amethyst Purple'),
  cyanGlow('CYAN', 'Cyan Glow'),
  neonOrange('ORANGE', 'Neon Orange');

  const GridColor(this.code, this.displayName);

  /// Stable identifier for serialization and persistence.
  final String code;

  /// English human-readable label.
  final String displayName;

  /// Resolves GridColor from stable code, case-insensitive.
  static GridColor? fromCode(String code) {
    final upper = code.trim().toUpperCase();
    for (final color in values) {
      if (color.code == upper || color.name.toUpperCase() == upper) {
        return color;
      }
    }
    return null;
  }
}
