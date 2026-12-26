import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_mobile/app/app_router.dart';
import 'package:gxk_mobile/bootstrap/bootstrap.dart';
import 'package:gxk_network/gxk_network.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bootstrap assembles all shared micro-packages without admin', () async {
    final AppRouter router = await bootstrap();

    expect(
      router.moduleIds,
      <String>['home', 'game', 'discovery', 'community', 'membership', 'auth', 'system'],
    );
    final List<String> paths = router.routes.map((dynamic r) => r.path as String).toList();
    expect(
      paths,
      containsAll(<String>[
        '/',
        '/games',
        '/games/hot',
        '/games/:articleId',
        '/search',
        '/discover/rank',
        '/community/notes',
        '/membership/checkin',
        '/me',
        '/login',
        '/system/game-box',
      ]),
    );
    expect(paths.any((String p) => p.startsWith('/admin')), isFalse);

    expect(GetIt.I.isRegistered<GameRepository>(), isTrue);
    expect(GetIt.I.isRegistered<AuthRepository>(), isTrue);
    expect(GetIt.I.isRegistered<DiscoveryRepository>(), isTrue);
    expect(GetIt.I.isRegistered<CommunityRepository>(), isTrue);
    expect(GetIt.I.isRegistered<MembershipRepository>(), isTrue);
    expect(GetIt.I.isRegistered<SystemRepository>(), isTrue);
    expect(GetIt.I.isRegistered<GameNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<AuthNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<GameApi>(), isTrue);
    expect(GetIt.I.isRegistered<AuthApi>(), isTrue);
    expect(GetIt.I<FieldCipher>().decrypt('LgegYi8Ye4+Qw4n2nVPDHw=='), 'gxkg');
  });
}
