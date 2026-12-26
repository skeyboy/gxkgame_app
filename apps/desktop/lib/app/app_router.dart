import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// App-wide root router assembled from every [AppModule] registered in DI.
///
/// The router instance is created *before* dependency injection runs (feature
/// modules resolve `RootStackRouter` from GetIt while they register), but the
/// route table itself is built lazily on first access, once all modules exist.
class AppRouter extends RootStackRouter {
  AppRouter({required List<AppModule> Function() modules}) : _modules = modules;

  final List<AppModule> Function() _modules;

  late final List<AutoRoute> _routes = _modules()
      .expand((AppModule module) => module.routes)
      .toList(growable: false);

  /// Module ids in merge order — used by diagnostics and tests.
  List<String> get moduleIds => _modules().map((AppModule m) => m.moduleId).toList(growable: false);

  @override
  List<AutoRoute> get routes => _routes;
}
