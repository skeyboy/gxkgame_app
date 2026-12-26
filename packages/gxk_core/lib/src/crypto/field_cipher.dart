import 'dart:convert';
import 'dart:typed_data';

import 'package:injectable/injectable.dart';
import 'package:pointycastle/export.dart';

import 'field_crypto_spec.dart';

/// Field-level cipher used by gxkgame.com.
///
/// AES-256-CBC with PKCS#7 padding. Ciphertext is standard Base64, plaintext is
/// UTF-8. The IV is fixed, so encryption is deterministic: the same plaintext
/// always produces the same ciphertext (e.g. `"True"` -> `BWEytLeADvK/qZvhssRw/Q==`).
///
/// The server encrypts selected string fields of its JSON responses and expects
/// passwords on auth endpoints to be encrypted with the very same scheme.
@lazySingleton
class FieldCipher {
  FieldCipher(this.spec)
      : _key = base64.decode(spec.keyBase64),
        _iv = base64.decode(spec.ivBase64) {
    if (_key.length != 32) {
      throw ArgumentError.value(_key.length, 'key', 'AES-256 requires a 32-byte key');
    }
    if (_iv.length != 16) {
      throw ArgumentError.value(_iv.length, 'iv', 'AES-CBC requires a 16-byte IV');
    }
  }

  final FieldCryptoSpec spec;
  final Uint8List _key;
  final Uint8List _iv;

  static final RegExp _base64Pattern = RegExp(r'^[A-Za-z0-9+/]+={0,2}$');
  static final RegExp _controlChars = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]');

  /// Encrypts [plaintext] (UTF-8) and returns Base64 ciphertext.
  String encrypt(String plaintext) {
    if (plaintext.isEmpty) {
      // PKCS#7 adds a whole 16-byte block of 0x10. PointyCastle's
      // PaddedBlockCipherImpl.process() assumes at least one input block, so
      // encrypt the padding block directly with CBC.
      final Uint8List paddingBlock = Uint8List(16)..fillRange(0, 16, 16);
      final CBCBlockCipher cbc = CBCBlockCipher(AESEngine())
        ..init(
          true,
          ParametersWithIV<KeyParameter>(KeyParameter(_key), Uint8List.fromList(_iv)),
        );
      return base64.encode(cbc.process(paddingBlock));
    }
    final cipher = _createCipher();
    cipher.init(
      true,
      PaddedBlockCipherParameters<CipherParameters, CipherParameters>(
        ParametersWithIV<KeyParameter>(KeyParameter(_key), Uint8List.fromList(_iv)),
        null,
      ),
    );
    final out = cipher.process(Uint8List.fromList(utf8.encode(plaintext)));
    return base64.encode(out);
  }

  /// Returns the decrypted plaintext, or `null` when [value] is not a valid
  /// ciphertext produced with this key/iv (plain text, other Base64, garbage…).
  String? decryptOrNull(String? value) {
    if (value == null || !looksLikeCiphertext(value)) return null;
    try {
      final raw = base64.decode(value);
      final cipher = _createCipher();
      cipher.init(
        false,
        PaddedBlockCipherParameters<CipherParameters, CipherParameters>(
          ParametersWithIV<KeyParameter>(KeyParameter(_key), Uint8List.fromList(_iv)),
          null,
        ),
      );
      final clear = cipher.process(raw);
      final text = utf8.decode(clear, allowMalformed: false);
      if (_controlChars.hasMatch(text)) return null;
      return text;
    } catch (_) {
      // Wrong padding, wrong UTF-8, wrong block size: not our ciphertext.
      return null;
    }
  }

  /// Decrypts [value] when possible, otherwise returns it unchanged.
  String decrypt(String value) => decryptOrNull(value) ?? value;

  /// Whether [value] has the shape of a Base64 ciphertext for this cipher.
  bool looksLikeCiphertext(String value) {
    if (value.length < 16 || value.length % 4 != 0) return false;
    if (!_base64Pattern.hasMatch(value)) return false;
    try {
      final raw = base64.decode(value);
      if (raw.isEmpty || raw.length % 16 != 0) return false;
      // Reject non-canonical Base64 (extra padding bits, whitespace tricks).
      return base64.encode(raw) == value;
    } catch (_) {
      return false;
    }
  }

  /// Recursively walks a decoded JSON tree and decrypts every string value that
  /// decrypts cleanly. Non-string values and plain text are left untouched, so
  /// the same routine works for mixed plaintext/ciphertext responses.
  Object? deepDecrypt(Object? node) {
    if (node is String) return decrypt(node);
    if (node is Map) {
      return <String, dynamic>{
        for (final MapEntry<dynamic, dynamic> entry in node.entries)
          '${entry.key}': deepDecrypt(entry.value),
      };
    }
    if (node is List) {
      return <Object?>[for (final Object? item in node) deepDecrypt(item)];
    }
    return node;
  }

  PaddedBlockCipherImpl _createCipher() =>
      PaddedBlockCipherImpl(PKCS7Padding(), CBCBlockCipher(AESEngine()));
}
