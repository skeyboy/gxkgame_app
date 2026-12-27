import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Mobile composition root widget.
///
/// The app layer owns only the theme, localization provider and the root
/// router. The tabbed shell is the initial route (`GxkMobileShellPage`) and
/// every screen comes from a feature module's route list.
class GxkMobileApp extends StatelessWidget {
  const GxkMobileApp({required this.router, super.key});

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
        routerConfig: router.config(
          // OS links are handled by DeepLinkService after the navigator mounts;
          // letting auto_route consume them can throw before routes exist.
          deepLinkBuilder: (PlatformDeepLink deepLink) {
            debugPrint('OS deep link intercepted: ${deepLink.uri}');
            return DeepLink.defaultPath;
          },
        ),
      ),
    );
  }
}
