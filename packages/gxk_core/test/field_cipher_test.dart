import 'dart:convert';
import 'package:test/test.dart';
import 'package:gxk_core/gxk_core.dart';

void main() {
  final FieldCipher cipher = FieldCipher(FieldCryptoSpec.gxkgame);

  group('FieldCipher (AES-256-CBC / PKCS#7)', () {
    test('spec has 32-byte key and 16-byte IV', () {
      expect(base64.decode(FieldCryptoSpec.gxkgame.keyBase64).length, 32);
      expect(base64.decode(FieldCryptoSpec.gxkgame.ivBase64).length, 16);
    });

    test('decrypts real captured ciphertexts', () {
      expect(
        cipher.decrypt('LXbvEu1ZMLymRonTJINAgj+p6TC2wWfoaKnbE9QhltVboqn/VHYskxEIVqlLUdjL'),
        '黑神话: 悟空 v1.0.21 【136GB】',
      );
      expect(cipher.decrypt('LgegYi8Ye4+Qw4n2nVPDHw=='), 'gxkg');
      expect(cipher.decrypt('jRrXw203W8FvIydxuE4rP8sOJcE2e4PbGpQVGXZDz5k='), '角色扮演,动作游戏');
    });

    test('encryption is deterministic (fixed IV) and round-trips UTF-8', () {
      expect(cipher.encrypt('True'), 'BWEytLeADvK/qZvhssRw/Q==');
      for (final String text in <String>[
        '',
        'True',
        'gxkg',
        '中文测试-roundtrip-123!@#',
        'https://pan.baidu.com/s/1LKZPQzWfLpXlgXKZCD86rQ?pwd=gxkg',
      ]) {
        final String ct = cipher.encrypt(text);
        expect(cipher.decrypt(ct), text);
        expect(cipher.looksLikeCiphertext(ct), isTrue);
      }
    });

    test('leaves plaintext and non-canonical Base64 unchanged', () {
      for (final String plain in <String>[
        '',
        'hello plain text',
        '93ouaatos4c0',
        'xdgame',
        'AAAAAAAAAAAAAAAAAAAAAA==',
      ]) {
        expect(cipher.decrypt(plain), plain);
      }
    });

    test('deepDecrypt handles mixed maps, lists and primitives', () {
      final Map<String, dynamic> input = <String, dynamic>{
        'code': 0,
        'message': '',
        'data': <String, dynamic>{
          'articleId': '93ouaatos4c0',
          'title': 'LgegYi8Ye4+Qw4n2nVPDHw==',
          'tags': null,
          'isFav': false,
          'nested': <Object?>[
            cipher.encrypt('嵌套中文'),
            'plain',
            42,
          ],
        },
      };
      final Map<String, dynamic> out = cipher.deepDecrypt(input) as Map<String, dynamic>;
      final Map<String, dynamic> data = out['data'] as Map<String, dynamic>;
      expect(data['articleId'], '93ouaatos4c0');
      expect(data['title'], 'gxkg');
      expect(data['tags'], isNull);
      expect(data['isFav'], isFalse);
      expect(data['nested'], <Object?>['嵌套中文', 'plain', 42]);
    });
  });

  group('parseGxkDate', () {
    test('parses all three formats observed on the wire', () {
      expect(parseGxkDate('06/11/2027 16:22:04'), DateTime(2027, 6, 11, 16, 22, 4));
      expect(parseGxkDate('Sunday, November 29, 2026'), DateTime(2026, 11, 29));
      expect(parseGxkDate('2026-11-29T22:58:48'), DateTime(2026, 11, 29, 22, 58, 48));
      expect(parseGxkDate(''), isNull);
      expect(parseGxkDate('not a date'), isNull);
    });
  });
}
