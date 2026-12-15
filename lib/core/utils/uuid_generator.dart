import 'dart:math';

/// Pure Dart UUID v4 generator (RFC 4122 compliant) using Random.secure().
/// Zero external package dependencies.
class UuidGenerator {
  const UuidGenerator._();

  static final Random _secureRandom = Random.secure();

  /// Generates an RFC 4122 UUID v4: xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
  static String generateV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // Version 4 (0100)
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // Variant RFC 4122 (10xx)

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Generates an attempt identifier based on UUID v4.
  static String generateAttemptId() => generateV4();

  /// Generates a unique reward identifier for idempotent reward claiming.
  static String generateRewardId() => generateV4();
}
