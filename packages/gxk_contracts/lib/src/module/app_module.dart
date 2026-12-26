import 'package:auto_route/auto_route.dart';

/// Descriptor every feature module implements and registers in DI.
///
/// The app layer collects all [AppModule]s via DI and merges their [routes]
/// into a single root router — the app never declares feature pages itself.
abstract interface class AppModule {
  /// Stable unique id, e.g. `game`, `auth`, `home`.
  String get moduleId;

  /// Routes owned by the module (auto_route pages generated inside the module).
  List<AutoRoute> get routes;
}
