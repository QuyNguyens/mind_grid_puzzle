import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../theme/app_theme.dart';

/// Responsive Gameplay screen header styled after Graph Coloring's GameHeader.
/// Clearly displays the current chapter number, actual chapter name, and current
/// zero-padded level number without unnecessary truncation on smaller devices.
class GameplayHeader extends StatelessWidget {
  const GameplayHeader({
    super.key,
    required this.title,
    this.chapterLabel,
    required this.onBackPressed,
  });

  /// Main title formatted as `<Chapter Name> - Level XX`.
  final String title;

  /// Optional chapter eyebrow label (e.g., "CHAPTER 1").
  final String? chapterLabel;

  /// Callback invoked when the back button is pressed.
  final VoidCallback onBackPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Material(
        color: AppColors.backgroundPrimary,
        child: SafeArea(
          bottom: false,
          child: Container(
            constraints: const BoxConstraints(minHeight: kToolbarHeight),
            padding: const EdgeInsets.fromLTRB(4, 6, 16, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: l10n.buttonBack,
                  style: const ButtonStyle(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                  onPressed: onBackPressed,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (chapterLabel != null) ...[
                        Text(
                          chapterLabel!,
                          maxLines: 1,
                          softWrap: true,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                            letterSpacing: 0.65,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        title,
                        softWrap: true,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15.5,
                          height: 1.22,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
