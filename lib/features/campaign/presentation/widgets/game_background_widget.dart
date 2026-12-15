import 'package:flutter/material.dart';

/// Midnight Slate / Deep Navy ambient puzzle background matching the
/// Graph Coloring design family while showcasing a subtle Mind Grid motif.
class GameBackgroundWidget extends StatelessWidget {
  const GameBackgroundWidget({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: CustomPaint(
            painter: _MindGridBackgroundPainter(),
          ),
        ),
        child,
      ],
    );
  }
}

class _MindGridBackgroundPainter extends CustomPainter {
  const _MindGridBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 1. Primary Midnight Slate / Deep Navy vertical gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0F172A), // Slate 900
          Color(0xFF131D33), // Deep Midnight Blue
          Color(0xFF0B1120), // Obsidian Slate 950
        ],
        stops: [0.0, 0.45, 1.0],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    // 2. Soft Radial Ambient Depth
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -0.15),
        radius: 0.85,
        colors: [
          const Color(0xFF1E293B).withValues(alpha: 0.5),
          Colors.transparent,
        ],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, glowPaint);

    // 3. Low-opacity Micro Dot Grid Pattern
    const double step = 28.0;
    final dotPaint = Paint()
      ..color = const Color(0xFF334155).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final cols = (size.width / step).ceil() + 1;
    final rows = (size.height / step).ceil() + 1;

    for (int i = 0; i < cols; i++) {
      for (int j = 0; j < rows; j++) {
        canvas.drawCircle(Offset(i * step, j * step), 1.0, dotPaint);
      }
    }

    // 4. Subtle geometric grid corner watermarks (Mind Grid identity)
    _drawGridWatermark(canvas, size);
  }

  void _drawGridWatermark(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFF475569).withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final fillPaint = Paint()
      ..color = const Color(0xFF64748B).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    // Top-right 3x3 subtle cluster
    _drawMiniCluster(
      canvas,
      origin: Offset(size.width - 96, 24),
      cellSize: 22,
      gap: 6,
      filledIndices: const {1, 4, 6},
      strokePaint: strokePaint,
      fillPaint: fillPaint,
    );

    // Bottom-left 3x3 subtle cluster
    _drawMiniCluster(
      canvas,
      origin: Offset(20, size.height - 108),
      cellSize: 22,
      gap: 6,
      filledIndices: const {0, 4, 8},
      strokePaint: strokePaint,
      fillPaint: fillPaint,
    );
  }

  void _drawMiniCluster(
    Canvas canvas, {
    required Offset origin,
    required double cellSize,
    required double gap,
    required Set<int> filledIndices,
    required Paint strokePaint,
    required Paint fillPaint,
  }) {
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        final index = r * 3 + c;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            origin.dx + c * (cellSize + gap),
            origin.dy + r * (cellSize + gap),
            cellSize,
            cellSize,
          ),
          const Radius.circular(5),
        );
        if (filledIndices.contains(index)) {
          canvas.drawRRect(rect, fillPaint);
        }
        canvas.drawRRect(rect, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
