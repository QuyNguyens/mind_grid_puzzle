import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../ads/application/ad_providers.dart';

/// Modal dialog presented when all 3 shields are exhausted during a level,
/// offering a Rewarded Ad opportunity to restore 3 shields before committing defeat.
class ShieldRevivalDialog extends ConsumerStatefulWidget {
  const ShieldRevivalDialog({
    super.key,
    required this.onRevived,
    required this.onDeclined,
  });

  final VoidCallback onRevived;
  final VoidCallback onDeclined;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onRevived,
    required VoidCallback onDeclined,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ShieldRevivalDialog(
        onRevived: onRevived,
        onDeclined: onDeclined,
      ),
    );
  }

  @override
  ConsumerState<ShieldRevivalDialog> createState() =>
      _ShieldRevivalDialogState();
}

class _ShieldRevivalDialogState extends ConsumerState<ShieldRevivalDialog> {
  bool _isLoadingAd = false;
  String? _errorMessage;

  Future<void> _handleWatchAd() async {
    if (_isLoadingAd) return;

    setState(() {
      _isLoadingAd = true;
      _errorMessage = null;
    });

    final adService = ref.read(rewardedAdServiceProvider);

    bool earned = false;
    final shown = await adService.showRewardedAd(
      rewardType: RewardType.extraShield,
      onUserEarnedReward: (type, amount) {
        earned = true;
      },
      onAdFailedToShow: (error) {
        if (mounted) {
          setState(() {
            _isLoadingAd = false;
            _errorMessage = error;
          });
        }
      },
      onAdDismissed: () {
        if (mounted) {
          if (earned) {
            Navigator.of(context).pop();
            widget.onRevived();
          } else {
            setState(() {
              _isLoadingAd = false;
            });
          }
        }
      },
    );

    if (!shown && mounted) {
      setState(() {
        _isLoadingAd = false;
        _errorMessage ??= 'Quảng cáo chưa sẵn sàng. Vui lòng thử lại sau vài giây.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.accent, width: 1.8),
      ),
      elevation: 20,
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Shield Revival Icon Badge
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.accent.withValues(alpha: 0.15),
                  border: Border.all(color: AppColors.accent, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.shield_rounded,
                  color: AppColors.accent,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Title
              Text(
                l10n.shieldRevivalTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // 3. Subtitle / Call to Action
              Text(
                l10n.shieldRevivalMessage,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),

              // 4. Error Message if present
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.error),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.errorText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

              // 5. Watch Ad Button: Revive 3 Shields
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isLoadingAd
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_circle_fill_rounded, size: 22),
                  label: Text(
                    _isLoadingAd
                        ? (isVi ? 'Đang tải...' : 'Loading...')
                        : (isVi ? 'Hồi phục 3 khiên' : 'Restore 3 Shields'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _isLoadingAd ? null : _handleWatchAd,
                ),
              ),
              const SizedBox(height: 10),

              // 6. Decline Button: Confirm Defeat
              SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textMuted,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isLoadingAd
                      ? null
                      : () {
                          Navigator.of(context).pop();
                          widget.onDeclined();
                        },
                  child: Text(
                    isVi ? 'Bỏ cuộc' : 'Give Up',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
