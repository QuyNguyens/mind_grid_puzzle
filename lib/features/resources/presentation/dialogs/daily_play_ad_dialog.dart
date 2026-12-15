import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';
import '../../../ads/application/ad_providers.dart';
import '../../application/resource_providers.dart';

/// Modal dialog presented when daily play attempts are exhausted (0 remaining),
/// prompting the player to watch a Rewarded Ad to earn 1 additional play attempt.
class DailyPlayAdDialog extends ConsumerStatefulWidget {
  const DailyPlayAdDialog({
    super.key,
    this.onAttemptGranted,
  });

  final VoidCallback? onAttemptGranted;

  static Future<bool?> show(
    BuildContext context, {
    VoidCallback? onAttemptGranted,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => DailyPlayAdDialog(
        onAttemptGranted: onAttemptGranted,
      ),
    );
  }

  @override
  ConsumerState<DailyPlayAdDialog> createState() => _DailyPlayAdDialogState();
}

class _DailyPlayAdDialogState extends ConsumerState<DailyPlayAdDialog> {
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
      rewardType: RewardType.extraDailyPlay,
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
      onAdDismissed: () async {
        if (mounted) {
          if (earned) {
            await ref
                .read(dailyPlayNotifierProvider.notifier)
                .addRewardedAttempt(amount: 1);
            if (mounted) {
              Navigator.of(context).pop(true);
              widget.onAttemptGranted?.call();
            }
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
        side: const BorderSide(color: AppColors.warning, width: 1.5),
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
              // 1. Daily Play Icon Badge
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.warningSurface,
                  border: Border.all(color: AppColors.warning, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.warning.withValues(alpha: 0.3),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.warning,
                  size: 42,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Title
              Text(
                l10n.dailyPlayAdTitle,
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
                l10n.dailyPlayAdMessage,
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

              // 5. Watch Ad Button: +1 Play Attempt
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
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
                        : (isVi
                            ? 'Xem quảng cáo (+1 Lượt chơi)'
                            : 'Watch Ad (+1 Play)'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: _isLoadingAd ? null : _handleWatchAd,
                ),
              ),
              const SizedBox(height: 10),

              // 6. Close Button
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
                      : () => Navigator.of(context).pop(false),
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
