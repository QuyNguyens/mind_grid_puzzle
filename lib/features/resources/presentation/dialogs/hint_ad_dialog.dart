import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../ads/application/ad_providers.dart';

/// Modal dialog presented when free hints are exhausted for a level,
/// prompting the player to watch a Rewarded Ad to earn 1 additional Hint credit.
class HintAdDialog extends ConsumerStatefulWidget {
  const HintAdDialog({
    super.key,
    required this.onRewardGranted,
  });

  final VoidCallback onRewardGranted;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onRewardGranted,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => HintAdDialog(onRewardGranted: onRewardGranted),
    );
  }

  @override
  ConsumerState<HintAdDialog> createState() => _HintAdDialogState();
}

class _HintAdDialogState extends ConsumerState<HintAdDialog> {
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
      rewardType: RewardType.extraHint,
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
            widget.onRewardGranted();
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
        side: const BorderSide(color: AppColors.hints, width: 1.5),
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
              // 1. Hint Icon Badge
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.hints.withValues(alpha: 0.15),
                  border: Border.all(color: AppColors.hints, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.hints.withValues(alpha: 0.3),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lightbulb_rounded,
                  color: AppColors.hints,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Title
              Text(
                l10n.hintAdTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // 3. Message
              Text(
                l10n.hintAdMessage,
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

              // 5. Watch Ad Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.hints,
                    foregroundColor: Colors.black87,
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
                            color: Colors.black87,
                          ),
                        )
                      : const Icon(Icons.play_circle_fill_rounded, size: 22),
                  label: Text(
                    _isLoadingAd
                        ? (isVi ? 'Đang tải...' : 'Loading...')
                        : (isVi ? 'Xem quảng cáo (+1 Gợi ý)' : 'Watch Ad (+1 Hint)'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _isLoadingAd ? null : _handleWatchAd,
                ),
              ),
              const SizedBox(height: 10),

              // 6. Cancel Button
              SizedBox(
                width: double.infinity,
                height: 42,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isLoadingAd
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(
                    l10n.buttonBack,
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
