import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../domain/entities/grid_color.dart';
import '../theme/grid_color_mapper.dart';

/// Modal dialog providing interactive visual guidance on MindGrid puzzle mechanics.
/// Accurately details the 2-phase gameplay flow, color assignment, assists, and scoring rules.
class HowToPlayDialog extends StatelessWidget {
  const HowToPlayDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(
          color: AppColors.borderSubtle,
          width: 1.5,
        ),
      ),
      elevation: 20,
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              // 1. Header Icon
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.15),
                  border: Border.all(color: AppColors.accent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.25),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.accent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 14),

              // 2. Title & Subtitle
              Text(
                l10n.howToPlay,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                isVi
                    ? 'Làm chủ trí nhớ thị giác qua 2 giai đoạn cốt lõi'
                    : 'Master your visual memory in two core phases',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // 3. Scrollable Instructions
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderHairline),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Section 1: Objective
                        _buildSectionHeader(
                          number: '1',
                          title: isVi ? 'Mục tiêu trò chơi' : 'The Objective',
                          icon: Icons.flag_rounded,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isVi
                              ? 'Tái hiện chính xác mẫu màu sắc ẩn của lưới bảng bằng trí nhớ trước khi hết thời gian và không vượt quá 3 lần sai.'
                              : 'Reconstruct the hidden color pattern of the grid entirely from memory before time runs out without exceeding 3 mistakes.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.borderHairline),

                        // Section 2: Phase 1 - Memorization
                        _buildSectionHeader(
                          number: '2',
                          title: isVi ? 'Giai đoạn 1: Ghi nhớ' : 'Phase 1: Memorize',
                          icon: Icons.timer_outlined,
                          color: AppColors.warning,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isVi
                              ? 'Khi bắt đầu màn chơi, bảng lưới sẽ hiển thị toàn bộ màu sắc trong vài giây. Hãy tập trung quan sát vị trí từng ô màu trước khi thanh đếm ngược về 0 (hoặc bấm nút Bỏ qua để bắt đầu ngay).'
                              : 'At the start of each level, the complete colored pattern is revealed for a few seconds. Memorize the cell colors before the timer reaches 0 (or tap Skip to start immediately).',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Visual mini palette sample
                        Row(
                          children: [
                            _buildColorChip(GridColor.crimsonRed),
                            const SizedBox(width: 6),
                            _buildColorChip(GridColor.cobaltBlue),
                            const SizedBox(width: 6),
                            _buildColorChip(GridColor.emeraldGreen),
                            const SizedBox(width: 6),
                            _buildColorChip(GridColor.amberYellow),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isVi ? 'Mẫu màu rực rỡ' : 'Vibrant colors',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 22, color: AppColors.borderHairline),

                        // Section 3: Phase 2 - Reconstruction & Interaction
                        _buildSectionHeader(
                          number: '3',
                          title: isVi
                              ? 'Giai đoạn 2: Tái hiện & Cách tô màu'
                              : 'Phase 2: Recall & Coloring Controls',
                          icon: Icons.touch_app_rounded,
                          color: AppColors.success,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isVi
                              ? 'Bảng mẫu sẽ ẩn đi thành các ô trống. Hãy thực hiện theo quy trình tô màu mượt mà sau:'
                              : 'The pattern is hidden into blank cells. Follow the streamlined coloring flow:',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Interactive Visual Demonstration
                        _buildInteractiveIllustration(isVi),
                        const SizedBox(height: 8),

                        // Step 1: Choose a Color
                        _buildStepItem(
                          step: '1',
                          title: isVi ? 'Bước 1: Chọn màu từ bảng màu' : 'Step 1: Choose a Color',
                          text: isVi
                              ? 'Chạm vào một màu trên thanh bảng màu phía dưới. Màu được chọn sẽ phát sáng và có dấu tích (✓), sẵn sàng để bạn tô vào các ô.'
                              : 'Tap a color from the bottom palette bar. The selected color glows with a checkmark (✓), armed and ready to paint.',
                          icon: Icons.palette_outlined,
                        ),

                        // Step 2: Color Multiple Cells
                        _buildStepItem(
                          step: '2',
                          title: isVi ? 'Bước 2: Chạm tô liên tục nhiều ô' : 'Step 2: Color Multiple Cells',
                          text: isVi
                              ? 'Màu đã chọn luôn giữ trạng thái kích hoạt! Bạn có thể chạm liên tiếp vào nhiều ô trên lưới để tô màu mà KHÔNG cần phải chọn lại màu trước mỗi ô.'
                              : 'The selected color remains persistently active! Tap multiple grid cells consecutively to apply the color WITHOUT re-selecting it each time.',
                          icon: Icons.touch_app_rounded,
                        ),

                        // Step 3: Drag and Drop
                        _buildStepItem(
                          step: '3',
                          title: isVi ? 'Bước 3: Kéo & Thả màu trực tiếp' : 'Step 3: Drag and Drop directly',
                          text: isVi
                              ? 'Ngoài cách chạm, bạn cũng có thể nhấn giữ và kéo trực tiếp một màu từ thanh bảng màu rồi thả vào ô mục tiêu trên lưới.'
                              : 'Alternatively, you can press, drag a color swatch directly from the palette, and drop it onto any target cell on the board.',
                          icon: Icons.pan_tool_alt_rounded,
                        ),

                        // Step 4: Switch Colors Anytime
                        _buildStepItem(
                          step: '4',
                          title: isVi ? 'Bước 4: Đổi màu bất cứ lúc nào' : 'Step 4: Switch Colors Anytime',
                          text: isVi
                              ? 'Khi muốn tô màu khác, chỉ cần chạm vào màu mới trên bảng màu. Màu mới sẽ ngay lập tức được kích hoạt để bạn tiếp tục tô các ô tiếp theo.'
                              : 'Whenever you want another color, simply tap a new color on the palette. It immediately becomes the active color for your subsequent taps.',
                          icon: Icons.swap_horiz_rounded,
                        ),

                        // Step 5: Complete the Puzzle
                        _buildStepItem(
                          step: '5',
                          title: isVi ? 'Bước 5: Khóa màu & Hoàn thành màn chơi' : 'Step 5: Lock Cells & Complete Puzzle',
                          text: isVi
                              ? 'Mỗi ô tô đúng sẽ được khóa vĩnh viễn (viền xanh lá). Mỗi ô tô sai tính 1 lỗi (tối đa 3 lỗi trước khi thất bại). Màn chơi hoàn thành khi TOÀN BỘ các ô đều được tái hiện chính xác!'
                              : 'Correct color locks the cell permanently (green confirmation). Wrong color incurs 1 mistake (maximum 3 mistakes allowed). The level is complete when ALL grid cells match the original pattern!',
                          icon: Icons.task_alt_rounded,
                        ),
                        const SizedBox(height: 4),

                        _buildResultRow(
                          icon: Icons.check_circle_rounded,
                          color: AppColors.successText,
                          label: isVi
                              ? 'Đúng: Ô được khóa màu vĩnh viễn (xanh lá).'
                              : 'Correct: Cell locks permanently (green confirmation).',
                        ),
                        const SizedBox(height: 4),
                        _buildResultRow(
                          icon: Icons.cancel_rounded,
                          color: AppColors.error,
                          label: isVi
                              ? 'Sai: Ghi nhận 1 lỗi. Tối đa 3 lỗi trước khi thất bại!'
                              : 'Wrong: Incurs 1 mistake. Maximum 3 mistakes allowed!',
                        ),
                        const Divider(height: 22, color: AppColors.borderHairline),

                        // Section 4: Assists
                        _buildSectionHeader(
                          number: '4',
                          title: isVi ? 'Trợ giúp khi gặp khó' : 'Assists & Power-ups',
                          icon: Icons.auto_awesome_rounded,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: 6),
                        _buildAssistRow(
                          icon: Icons.lightbulb_rounded,
                          color: AppColors.hints,
                          title: isVi ? 'Gợi ý (Hint)' : 'Hint',
                          desc: isVi
                              ? 'Tự động mở và khóa đúng 1 ô ngẫu nhiên.'
                              : 'Reveals and locks 1 cell automatically.',
                        ),
                        const SizedBox(height: 6),
                        _buildAssistRow(
                          icon: Icons.remove_red_eye_rounded,
                          color: AppColors.replay,
                          title: isVi ? 'Xem lại (Replay)' : 'Replay Peek',
                          desc: isVi
                              ? 'Xem lại bảng mẫu ban đầu trong 3 giây.'
                              : 'Peeks at the target pattern for 3 seconds.',
                        ),
                        const Divider(height: 22, color: AppColors.borderHairline),

                        // Section 5: Star Rating
                        _buildSectionHeader(
                          number: '5',
                          title: isVi ? 'Xếp hạng sao (1 - 3 Sao)' : 'Star Rating Rules',
                          icon: Icons.star_rounded,
                          color: AppColors.warning,
                        ),
                        const SizedBox(height: 6),
                        _buildStarRow(
                          stars: '⭐⭐⭐',
                          label: isVi
                              ? 'Vàng: 0 lỗi, không dùng Gợi ý/Xem lại, dưới mốc giờ Vàng.'
                              : 'Gold: 0 mistakes, no Hint/Replay, within Gold time.',
                        ),
                        const SizedBox(height: 4),
                        _buildStarRow(
                          stars: '⭐⭐',
                          label: isVi
                              ? 'Bạc: Dưới mốc giờ Bạc (hoặc 1 lỗi / có dùng trợ giúp).'
                              : 'Silver: Within Silver time (or 1 mistake/assist used).',
                        ),
                        const SizedBox(height: 4),
                        _buildStarRow(
                          stars: '⭐',
                          label: isVi
                              ? 'Đồng: Hoàn thành màn với 2 lỗi hoặc ngoài giờ Bạc.'
                              : 'Bronze: Completed with 2 mistakes or outside Silver time.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 4. Got it Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    isVi ? 'Đã hiểu & Sẵn sàng!' : 'Got it, Let\'s Play!',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildSectionHeader({
    required String number,
    required String title,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.2),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepItem({
    required String step,
    required String title,
    required String text,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderHairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveIllustration(bool isVi) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildMiniSwatch(GridColor.crimsonRed, isSelected: false),
              const SizedBox(width: 8),
              _buildMiniSwatch(GridColor.cobaltBlue, isSelected: true),
              const SizedBox(width: 8),
              _buildMiniSwatch(GridColor.emeraldGreen, isSelected: false),
              const SizedBox(width: 8),
              _buildMiniSwatch(GridColor.amberYellow, isSelected: false),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isVi
                ? 'Màu Xanh Biển được chọn (đang kích hoạt)'
                : 'Cobalt Blue selected (active tool)',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildMiniCell(
                color: AppColors.gridBlue,
                isLocked: true,
                label: '✓',
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              _buildMiniCell(
                color: AppColors.gridBlue,
                isLocked: true,
                label: '✓',
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.touch_app_rounded,
                size: 14,
                color: AppColors.accent,
              ),
              const SizedBox(width: 6),
              _buildMiniCell(
                color: AppColors.gridCellEmpty,
                isLocked: false,
                label: '?',
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isVi
                ? 'Chạm liên tiếp để tô nhiều ô bằng màu đang kích hoạt'
                : 'Tap multiple cells consecutively with the active color',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniSwatch(GridColor color, {required bool isSelected}) {
    return Container(
      width: isSelected ? 24 : 20,
      height: isSelected ? 24 : 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.toColor,
        border: Border.all(
          color: isSelected ? Colors.white : Colors.white38,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: color.toColor.withValues(alpha: 0.8),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
      child: isSelected
          ? Icon(Icons.check_rounded, size: 14, color: color.onColor)
          : null,
    );
  }

  Widget _buildMiniCell({
    required Color color,
    required bool isLocked,
    required String label,
  }) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isLocked ? AppColors.success : AppColors.gridCellBorder,
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isLocked ? Colors.white : AppColors.textMuted,
        ),
      ),
    );
  }

  Widget _buildResultRow({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAssistRow({
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$title: ',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                TextSpan(
                  text: desc,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStarRow({required String stars, required String label}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(stars, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildColorChip(GridColor color) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color.toColor,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white24, width: 1),
      ),
    );
  }
}
