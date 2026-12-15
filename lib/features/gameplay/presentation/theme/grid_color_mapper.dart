import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/entities/grid_color.dart';

/// Extension mapping domain GridColor enum to visual Flutter design tokens.
extension GridColorMapper on GridColor {
  /// Visual background color corresponding to this GridColor.
  Color get toColor {
    switch (this) {
      case GridColor.crimsonRed:
        return AppColors.gridRed;
      case GridColor.cobaltBlue:
        return AppColors.gridBlue;
      case GridColor.emeraldGreen:
        return AppColors.gridGreen;
      case GridColor.amberYellow:
        return AppColors.gridYellow;
      case GridColor.amethystPurple:
        return AppColors.gridPurple;
      case GridColor.cyanGlow:
        return AppColors.gridCyan;
      case GridColor.neonOrange:
        return AppColors.gridOrange;
    }
  }

  /// High-contrast foreground text/icon color for content rendered on this background.
  Color get onColor {
    switch (this) {
      case GridColor.amberYellow:
      case GridColor.cyanGlow:
        return Colors.black87;
      default:
        return Colors.white;
    }
  }
}
