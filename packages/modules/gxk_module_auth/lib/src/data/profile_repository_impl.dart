import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_auth/src/data/auth_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [ProfileRepository].
///
/// Profile reads use `GET /auth/userInfo?id=<currentUserId>`; both profile
/// editing and password changes go through `POST /auth/saveUser`, whose
/// `oldPassword` / `newPassword` fields carry AES-256-CBC ciphertext produced
/// by [FieldCipher] (the web client shares this endpoint; exact password field
/// names still need final packet-capture confirmation).
@Singleton(as: ProfileRepository)
class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._api, this._cipher, this._authRepository);

  final InteractionApi _api;
  final FieldCipher _cipher;
  final AuthRepository _authRepository;

  @override
  Future<UserProfile> fetchProfile() async {
    final String userId = _requireUserId();
    final UserInfoEnvelopeDto dto = await guardGxkApi(() => _api.fetchUserInfo(userId));
    if (dto.code != 0 || dto.data == null) {
      throw AppFailure.business(
        dto.code == 0 ? -1 : dto.code,
        dto.message.isEmpty ? '获取用户资料失败' : dto.message,
      );
    }
    return dto.data!.toProfile();
  }

  @override
  Future<void> saveProfile({required String name, String? email}) async {
    final String userId = _requireUserId();
    final String trimmed = name.trim();
    if (trimmed.length < 3 || trimmed.length > 50) {
      throw AppFailure.business(-1, '用户名需为 3–50 个字符');
    }
    final String? trimmedEmail = email?.trim();
    if (trimmedEmail != null &&
        trimmedEmail.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      throw AppFailure.business(-1, '邮箱格式不正确');
    }
    final ApiAckDto ack = await guardGxkApi(
      () => _api.saveUser(
        SaveUserRequestDto(
          id: userId,
          name: trimmed,
          email: trimmedEmail == null || trimmedEmail.isEmpty ? null : trimmedEmail,
        ),
      ),
    );
    _ensureAck(ack, '保存资料失败');
  }

  @override
  Future<void> changePassword({required String oldPassword, required String newPassword}) async {
    if (newPassword.length < 6) {
      throw AppFailure.business(-1, '新密码至少 6 位');
    }
    final String userId = _requireUserId();
    final ApiAckDto ack = await guardGxkApi(
      () => _api.saveUser(
        SaveUserRequestDto(
          id: userId,
          oldPassword: _cipher.encrypt(oldPassword),
          newPassword: _cipher.encrypt(newPassword),
        ),
      ),
    );
    _ensureAck(ack, '修改密码失败');
  }

  String _requireUserId() {
    final String? userId = _authRepository.currentSession?.user.userId;
    if (userId == null || userId.isEmpty) {
      throw const AppFailure.unauthorized();
    }
    return userId;
  }

  void _ensureAck(ApiAckDto ack, String fallback) {
    if (ack.code != 0) {
      throw AppFailure.business(ack.code, ack.message.isEmpty ? fallback : ack.message);
    }
  }
}
