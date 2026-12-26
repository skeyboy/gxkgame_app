import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Desktop composition root widget.
///
/// The app layer owns only the shell: theme, localization provider and the
/// root router. Every screen comes from a feature module's route list.
class GxkDesktopApp extends StatelessWidget {
  const GxkDesktopApp({required this.router, super.key});

  final RootStackRouter router;

  @override
  Widget build(BuildContext context) {
    return TranslationProvider(
      child: MaterialApp.router(
        onGenerateTitle: (BuildContext context) => context.t.appTitle,
        debugShowCheckedModeBanner: false,
        theme: GxkTheme.light(),
        darkTheme: GxkTheme.dark(),
        themeMode: ThemeMode.system,
        routerConfig: router.config(),
      ),
    );
  }
}
