import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/gxk_network.dart';

extension LoginDataDtoMapper on LoginDataDto {
  /// Tolerates both the flat payload (`data.userId`, `data.email`, …) that the
  /// web client reads and a nested `data.user` object.
  AuthUser toUser() {
    final AuthUserDto? nested = user;
    return AuthUser(
      userId: nested?.userId ?? userId ?? '',
      email: nested?.email ?? email,
      name: nested?.name ?? name,
      surname: nested?.surname ?? surname,
      expTime: parseGxkDate(nested?.expTime ?? expTime),
      isPremium: nested?.isPremium ?? isPremium ?? false,
      isAdmin: nested?.isAdmin ?? isAdmin ?? false,
    );
  }
}
