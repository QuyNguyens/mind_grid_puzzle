import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';
import '../../domain/entities/cell_status.dart';
import '../../domain/entities/game_phase.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/grid_color.dart';
import '../../domain/entities/grid_position.dart';
import '../../domain/entities/memory_session.dart';
import '../theme/grid_color_mapper.dart';

/// Responsive, interactive grid widget for MindGrid.
///
/// Features:
/// - Full pattern reveal during Memorize and 3-second Replay phases.
/// - Hidden pattern with selective color reveal and lock feedback in Recall phase.
/// - Selected coordinate border indicator.
/// - Rejection / mistake visual feedback.
/// - Drag-and-drop target integration with live hover preview.
class MindGridBoardWidget extends StatelessWidget {
  const MindGridBoardWidget({
    super.key,
    required this.session,
    required this.onCellTap,
    this.onColorDropped,
    this.forceReveal = false,
  });

  final MemorySession session;
  final void Function(GridPosition position) onCellTap;
  final void Function(GridPosition position, GridColor color)? onColorDropped;
  final bool forceReveal;

  @override
  Widget build(BuildContext context) {
    final board = session.board;
    final isRevealPhase = forceReveal ||
        session.phase == GamePhase.memorizing || session.phase == GamePhase.replaying;

    return AspectRatio(
      aspectRatio: board.columns / board.rows,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.gridBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isRevealPhase
                ? AppColors.accent.withValues(alpha: 0.6)
                : AppColors.borderSubtle,
            width: isRevealPhase ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isRevealPhase
                  ? AppColors.accent.withValues(alpha: 0.15)
                  : Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final spacing = 8.0;
            final totalHorizontalSpacing = (board.columns - 1) * spacing;
            final totalVerticalSpacing = (board.rows - 1) * spacing;

            final cellWidth =
                (constraints.maxWidth - totalHorizontalSpacing) / board.columns;
            final cellHeight =
                (constraints.maxHeight - totalVerticalSpacing) / board.rows;

            return Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(board.rows, (row) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(board.columns, (col) {
                    final pos = GridPosition(row, col);
                    final cell = board.getCell(pos);
                    final isSelected = session.selectedPosition == pos;

                    return SizedBox(
                      width: cellWidth,
                      height: cellHeight,
                      child: DragTarget<GridColor>(
                        onWillAcceptWithDetails: (details) {
                          return session.canAcceptInput && !cell.isLocked;
                        },
                        onAcceptWithDetails: (details) {
                          if (session.canAcceptInput && !cell.isLocked) {
                            onColorDropped?.call(pos, details.data);
                          }
                        },
                        builder: (context, candidateData, rejectedData) {
                          final isHovered = candidateData.isNotEmpty &&
                              session.canAcceptInput &&
                              !cell.isLocked;
                          final hoverColor =
                              isHovered ? candidateData.first : null;

                          return _buildCellItem(
                            cell: cell,
                            isRevealPhase: isRevealPhase,
                            isSelected: isSelected,
                            isHovered: isHovered,
                            hoverColor: hoverColor,
                            onTap: () => onCellTap(pos),
                          );
                        },
                      ),
                    );
                  }),
                );
              }),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCellItem({
    required GridCell cell,
    required bool isRevealPhase,
    required bool isSelected,
    required bool isHovered,
    required GridColor? hoverColor,
    required VoidCallback onTap,
  }) {
    Color backgroundColor = AppColors.gridCellEmpty;
    Border border = Border.all(color: AppColors.gridCellBorder, width: 1.2);
    Widget? icon;

    if (isRevealPhase) {
      // Full pattern display mode
      backgroundColor = cell.targetColor.toColor;
      border = Border.all(
        color: Colors.white.withValues(alpha: 0.3),
        width: 1.5,
      );
    } else {
      // Active reconstruction mode
      if (cell.status == CellStatus.lockedCorrect) {
        backgroundColor = cell.targetColor.toColor;
        border = Border.all(color: AppColors.gridCellLocked, width: 2.0);
        icon = Icon(
          Icons.lock_rounded,
          size: 18,
          color: cell.targetColor.onColor.withValues(alpha: 0.8),
        );
      } else if (isHovered && hoverColor != null) {
        // Drag hover state on valid unlocked cell
        backgroundColor = hoverColor.toColor.withValues(alpha: 0.3);
        border = Border.all(color: hoverColor.toColor, width: 2.5);
        icon = Icon(
          Icons.colorize_rounded,
          size: 18,
          color: hoverColor.toColor,
        );
      } else if (cell.status == CellStatus.incorrect) {
        backgroundColor = cell.playerColor?.toColor ?? AppColors.gridCellEmpty;
        border = Border.all(color: AppColors.error, width: 2.2);
        icon = const Icon(
          Icons.close_rounded,
          size: 18,
          color: Colors.white,
        );
      } else if (isSelected) {
        backgroundColor = AppColors.surfaceElevated;
        border = Border.all(color: AppColors.gridCellSelected, width: 2.5);
      }
    }

    return GestureDetector(
      onTap: session.canAcceptInput && !cell.isLocked ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: border,
          boxShadow: isHovered && hoverColor != null
              ? [
                  BoxShadow(
                    color: hoverColor.toColor.withValues(alpha: 0.45),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ]
              : (isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ]
                  : null),
        ),
        child: Center(child: icon),
      ),
    );
  }
}
