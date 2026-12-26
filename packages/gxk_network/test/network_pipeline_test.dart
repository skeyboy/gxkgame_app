import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:test/test.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.statusCode, this.body);

  final int statusCode;
  final String body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: <String, List<String>>{
        HttpHeaders.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _MemoryTokenStore implements AuthTokenStore {
  _MemoryTokenStore(this._token);
  String? _token;

  @override
  String? get accessToken => _token;

  @override
  bool get hasToken => _token != null && _token!.isNotEmpty;

  @override
  void saveToken(String token) => _token = token;

  @override
  void clearToken() => _token = null;

  @override
  Future<void> restore() async {}
}

void main() {
  final FieldCipher cipher = FieldCipher(FieldCryptoSpec.gxkgame);
  final String rawSample = File('../../docs/data/sample_raw.json').readAsStringSync();

  group('FieldDecryptInterceptor + Retrofit GameApi', () {
    test('decrypts a captured real response before DTO deserialisation', () async {
      final _StubAdapter adapter = _StubAdapter(200, rawSample);
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://gxkgame.com/api'));
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(FieldDecryptInterceptor(cipher));

      final GameApi api = GameApi(dio);
      final GameDetailEnvelopeDto envelope = await api.fetchGameDetail(
        '93ouaatos4c0',
        userId: '0',
        type: 1,
      );

      expect(envelope.code, 0);
      expect(adapter.lastRequest!.path, '/game/93ouaatos4c0');
      expect(adapter.lastRequest!.queryParameters, <String, dynamic>{'userId': '0', 'type': 1});

      final GameDetailDto? d = envelope.data;
      expect(d, isNotNull);
      expect(d!.articleId, '93ouaatos4c0');
      expect(d.title, '黑神话: 悟空 v1.0.21 【136GB】');
      expect(d.code, 'gxkg');
      expect(d.categoryName, '角色扮演,动作游戏');
      expect(d.publishDate, 'Sunday, November 29, 2026');
      expect(d.downLink, contains('pan.baidu.com/s/'));
      expect(d.downLinkKQ, contains('pan.quark.cn/s/'));
      expect(d.contents, contains('《黑神话：悟空》是一款以中国神话为背景的动作角色扮演游戏'));
      expect(d.contents, contains('系统配置'));
      expect(d.visible, 'True');
      expect(d.ispan, 'True');
      expect(d.author, 'xdgame');
      expect(d.isFav, isFalse);
    });

    test('plaintext responses pass through untouched', () async {
      final String plainJson = jsonEncode(<String, dynamic>{
        'code': 0,
        'message': '',
        'data': <String, dynamic>{
          'articleId': 'abc',
          'title': 'Plain Title',
          'code': 'plain-code',
        },
      });
      final _StubAdapter adapter = _StubAdapter(200, plainJson);
      final Dio dio = Dio(BaseOptions(baseUrl: 'https://gxkgame.com/api'));
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(FieldDecryptInterceptor(cipher));

      final GameDetailDto? d = (await GameApi(dio).fetchGameDetailPlain(id: 'abc')).data;
      expect(d!.title, 'Plain Title');
      expect(d.code, 'plain-code');
    });
  });

  group('AuthInterceptor + GxkErrorInterceptor', () {
    test('adds Bearer token only when present', () async {
      final _MemoryTokenStore store = _MemoryTokenStore('jwt-token-123');
      final _StubAdapter adapter = _StubAdapter(200, '{"code":0,"message":"","data":null}');
      final Dio dio = Dio();
      dio.httpClientAdapter = adapter;
      dio.interceptors.addAll(<Interceptor>[AuthInterceptor(store), FieldDecryptInterceptor(cipher)]);

      await dio.get('/game/sta');
      expect(adapter.lastRequest!.headers['Authorization'], 'Bearer jwt-token-123');

      store.clearToken();
      await dio.get('/game/sta');
      expect(adapter.lastRequest!.headers.containsKey('Authorization'), isFalse);
    });

    test('maps HTTP 401 to AppFailure.unauthorized', () async {
      final _StubAdapter adapter = _StubAdapter(401, '{}');
      final Dio dio = Dio();
      dio.httpClientAdapter = adapter;
      dio.interceptors.add(const GxkErrorInterceptor());

      await expectLater(
        () => guardGxkApi(() => dio.get('/auth/userInfo')),
        throwsA(isA<AppFailure>().having((AppFailure f) => f.kind, 'kind', FailureKind.unauthorized)),
      );
    });
  });
}
