import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/entities/grid_color.dart';
import '../theme/grid_color_mapper.dart';

/// Horizontal palette bar enabling players to select, hold active, and drag colors to grid cells.
class ColorPaletteBarWidget extends StatelessWidget {
  const ColorPaletteBarWidget({
    super.key,
    required this.palette,
    required this.isEnabled,
    this.selectedColor,
    required this.onColorSelected,
  });

  final Set<GridColor> palette;
  final bool isEnabled;
  final GridColor? selectedColor;
  final void Function(GridColor color) onColorSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: palette.map((color) {
          final isSelected = color == selectedColor;
          return _buildPaletteItem(context, color, isSelected);
        }).toList(),
      ),
    );
  }

  Widget _buildPaletteItem(
    BuildContext context,
    GridColor color,
    bool isSelected,
  ) {
    final circle = AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: isEnabled ? 1.0 : 0.4,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: isSelected ? 48 : 42,
        height: isSelected ? 48 : 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.toColor,
          border: Border.all(
            color: isSelected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.6),
            width: isSelected ? 3.0 : 2.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? color.toColor.withValues(alpha: 0.85)
                  : color.toColor.withValues(alpha: 0.35),
              blurRadius: isSelected ? 14 : 8,
              spreadRadius: isSelected ? 2 : 0,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isSelected
            ? Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 24,
                  color: color.onColor,
                ),
              )
            : null,
      ),
    );

    if (!isEnabled) {
      return circle;
    }

    return Draggable<GridColor>(
      data: color,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        color: Colors.transparent,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.toColor,
            border: Border.all(color: Colors.white, width: 3.0),
            boxShadow: [
              BoxShadow(
                color: color.toColor.withValues(alpha: 0.6),
                blurRadius: 16,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.colorize_rounded,
              color: color.onColor.withValues(alpha: 0.9),
              size: 22,
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.35,
        child: circle,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onColorSelected(color),
        child: circle,
      ),
    );
  }
}
