import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_mobile/app/app_router.dart';
import 'package:gxk_mobile/app/gxk_mobile_app.dart';
import 'package:gxk_mobile/bootstrap/bootstrap.dart';
import 'package:gxk_routing/gxk_routing.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppRouter router = await bootstrap();
  runApp(
    ProviderScope(
      child: GxkMobileApp(router: router),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(GetIt.I<DeepLinkService>().start());
  });
}
