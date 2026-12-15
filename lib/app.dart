import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/campaign/presentation/screens/chapter_selection_screen.dart';
import 'features/settings/application/locale_notifier.dart';
import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';

/// Root Widget configuring Theme, Localization, and the primary Campaign Home screen.
class MindGridApp extends ConsumerWidget {
  const MindGridApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeLocale = ref.watch(localeNotifierProvider);

    return MaterialApp(
      title: 'Mind Grid',
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      locale: activeLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const ChapterSelectionScreen(),
    );
  }
}
