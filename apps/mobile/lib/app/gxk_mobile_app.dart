import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_ui/gxk_ui.dart';

import 'gxk_mobile_shell.dart';

/// Mobile composition root widget.
///
/// The app layer owns only the shell: theme, localization provider, the
/// persistent bottom navigation bar and the root router. Every screen comes
/// from a feature module's route list.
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
        builder: (BuildContext context, Widget? child) =>
            GxkMobileShell(router: router, child: child),
      ),
    );
  }
}
