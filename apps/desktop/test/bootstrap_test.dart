import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_desktop/app/app_router.dart';
import 'package:gxk_desktop/bootstrap/bootstrap.dart';
import 'package:gxk_network/gxk_network.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bootstrap assembles all micro-packages and merged module routes', () async {
    final AppRouter router = await bootstrap();

    expect(router.moduleIds, <String>['home', 'game', 'auth']);
    expect(
      router.routes.map((dynamic r) => r.path as String).toList(),
      <String>['/', '/games', '/games/hot', '/games/:articleId', '/login'],
    );

    expect(GetIt.I.isRegistered<GameRepository>(), isTrue);
    expect(GetIt.I.isRegistered<AuthRepository>(), isTrue);
    expect(GetIt.I.isRegistered<GameNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<AuthNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<GameApi>(), isTrue);
    expect(GetIt.I.isRegistered<AuthApi>(), isTrue);
    expect(GetIt.I<FieldCipher>().decrypt('LgegYi8Ye4+Qw4n2nVPDHw=='), 'gxkg');
  });
}
