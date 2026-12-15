import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';

/// Official brand emblem widget for Mind Grid.
/// Styled to match Graph Coloring's GameIconWidget framing (rounded square,
/// subtle cyan accent border and ambient glow) while showcasing Mind Grid's
/// vibrant 2x2 memory color tile motif.
class GameIconWidget extends StatelessWidget {
  const GameIconWidget({
    super.key,
    this.size = 32,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.24);
    final innerPadding = size * 0.16;
    final tileGap = size * 0.08;
    final tileRadius = Radius.circular(size * 0.11);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.tileSurface,
        borderRadius: borderRadius,
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.4),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.25),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.06),
          ),
        ],
      ),
      padding: EdgeInsets.all(innerPadding),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _buildTile(AppColors.gridCyan, tileRadius),
                ),
                SizedBox(width: tileGap),
                Expanded(
                  child: _buildTile(AppColors.gridYellow, tileRadius),
                ),
              ],
            ),
          ),
          SizedBox(height: tileGap),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _buildTile(AppColors.gridRed, tileRadius),
                ),
                SizedBox(width: tileGap),
                Expanded(
                  child: _buildTile(AppColors.gridGreen, tileRadius),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(Color color, Radius radius) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.all(radius),
      ),
    );
  }
}
