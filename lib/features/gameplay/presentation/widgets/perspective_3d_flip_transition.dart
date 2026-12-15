import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Reusable 3D perspective horizontal flip transition widget (180-degree rotation).
///
/// Rotation semantics:
/// - Progress 0.0: Front child fully visible at 0 degrees.
/// - Progress 0.0 -> 0.5: Front child rotates around Y-axis towards 90 degrees with perspective.
/// - Progress 0.5: Midpoint edge-on cutover; front child disappears, back child appears.
/// - Progress 0.5 -> 1.0: Back child rotates from -90 degrees to 0 degrees (counter-rotated by pi
///   so content is never mirrored).
/// - Progress 1.0: Back child fully visible at 180 degrees visual orientation.
///
/// Safety features:
/// - Automatically disables pointer input during transitions via [IgnorePointer].
/// - Realistic spatial perspective using Matrix4 entry (3, 2).
/// - Clean cutover avoids overlapping translucent states.
class Perspective3DFlipTransition extends StatelessWidget {
  const Perspective3DFlipTransition({
    super.key,
    required this.animation,
    required this.frontChild,
    required this.backChild,
    this.perspective = 0.001,
    this.alignment = Alignment.center,
  });

  /// Driven animation normalized between 0.0 (front) and 1.0 (back).
  final Animation<double> animation;

  /// Widget visible at the beginning of the transition (0.0 to 0.5).
  final Widget frontChild;

  /// Widget visible at the end of the transition (0.5 to 1.0).
  final Widget backChild;

  /// Perspective distortion strength (typically 0.001 to 0.002).
  final double perspective;

  /// Transform origin alignment (defaults to center).
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final progress = animation.value.clamp(0.0, 1.0);
        final isFront = progress < 0.5;
        final isTransitioning = progress > 0.0 && progress < 1.0;

        // Radians from 0 to pi (180 degrees)
        final angle = progress * math.pi;

        // Apply 3D perspective rotation around Y-axis.
        // For back child, counter-rotate by pi so content (text/icons) is not mirrored.
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, perspective)
          ..rotateY(isFront ? angle : angle - math.pi);

        return IgnorePointer(
          ignoring: isTransitioning,
          child: Transform(
            transform: matrix,
            alignment: alignment,
            child: isFront ? frontChild : backChild,
          ),
        );
      },
    );
  }
}
