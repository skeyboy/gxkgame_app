import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

/// Adapts the app-wide GetIt container to the contract-layer
/// [RouteServiceLocator] so invokers never import GetIt themselves.
class GetItRouteServiceLocator implements RouteServiceLocator {
  const GetItRouteServiceLocator(this._getIt);

  final GetIt _getIt;

  @override
  T get<T extends Object>() => _getIt.get<T>();

  @override
  bool isRegistered<T extends Object>() => _getIt.isRegistered<T>();
}
