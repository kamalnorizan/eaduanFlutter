import 'dart:async';

import 'package:eaduan/core/constants/app_strings.dart';
import 'package:eaduan/core/network/api_client.dart';
import 'package:eaduan/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/test_harness.dart';

ApiClient _client(
  Future<http.Response> Function(http.Request) handler, {
  String? token = 'tkn',
  Duration timeout = const Duration(seconds: 5),
}) => ApiClient(
  tokenProvider: () async => token,
  httpClient: MockClient(handler),
  timeout: timeout,
);

void main() {
  test('URL penuh = base URL + laluan /api/v1', () async {
    late Uri url;
    final api = _client((r) async {
      url = r.url;
      return jsonResponse(Fixtures.me);
    });
    await api.getJson('/api/v1/me');
    expect(url.toString(), 'https://aduan.akaun2u.my/api/v1/me');
  });

  test('204 tanpa kandungan tidak dinyahkod sebagai JSON', () async {
    final api = _client((_) async => http.Response('', 204));
    await expectLater(api.postNoContent('/api/v1/logout'), completes);
  });

  test('401 bertoken memanggil onUnauthorized; auth:false tidak', () async {
    var calls = 0;
    final api = _client(
      (_) async => jsonResponse(Fixtures.unauthenticated, 401),
    )..onUnauthorized = () => calls++;

    await expectLater(
      api.getJson('/api/v1/me'),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(calls, 1);

    await expectLater(
      api.postJson('/api/v1/login', auth: false, body: {}),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(calls, 1);

    await expectLater(
      api.postNoContent('/api/v1/logout', notifyUnauthorized: false),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(calls, 1);
  });

  test('422 menghuraikan message dan errors', () async {
    final api = _client(
      (_) async => jsonResponse(Fixtures.registerInvalid, 422),
    );
    try {
      await api.postJson('/api/v1/register', auth: false, body: {});
      fail('sepatutnya gagal');
    } on ValidationException catch (e) {
      expect(e.message, 'Sila masukkan nama. (and 3 more errors)');
      expect(e.firstError('email'), 'Alamat emel ini telah digunakan.');
      expect(e.errors['password'], hasLength(2));
    }
  });

  test('429 dengan dan tanpa Retry-After', () async {
    final withHeader = _client(
      (_) async => jsonResponse({}, 429, {'retry-after': '30'}),
    );
    await expectLater(
      withHeader.getJson('/api/v1/me'),
      throwsA(
        isA<TooManyRequestsException>()
            .having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 30),
            )
            .having(
              (e) => e.message,
              'message',
              AppStrings.errorTooManyRequestsRetry(30),
            ),
      ),
    );

    final noHeader = _client((_) async => http.Response('', 429));
    await expectLater(
      noHeader.getJson('/api/v1/me'),
      throwsA(
        isA<TooManyRequestsException>().having(
          (e) => e.message,
          'message',
          AppStrings.errorTooManyRequests,
        ),
      ),
    );
  });

  test('ClientException dan tamat masa -> NetworkException', () async {
    final offline = _client((_) => throw http.ClientException('offline'));
    await expectLater(
      offline.getJson('/api/v1/me'),
      throwsA(
        isA<NetworkException>().having(
          (e) => e.message,
          'message',
          AppStrings.errorNetwork,
        ),
      ),
    );

    final slow = _client(
      (_) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(
      slow.getJson('/api/v1/me'),
      throwsA(
        isA<NetworkException>().having(
          (e) => e.message,
          'message',
          AppStrings.errorTimeout,
        ),
      ),
    );
  });

  test('respons 200 bukan JSON -> ServerException', () async {
    final api = _client((_) async => http.Response('<html></html>', 200));
    await expectLater(
      api.getJson('/api/v1/me'),
      throwsA(
        isA<ServerException>().having(
          (e) => e.message,
          'message',
          AppStrings.errorUnexpectedResponse,
        ),
      ),
    );
  });

  test('tanpa token: tiada pengepala Authorization', () async {
    late http.Request captured;
    final api = _client((r) async {
      captured = r;
      return jsonResponse(Fixtures.me);
    }, token: null);
    await api.getJson('/api/v1/me');
    expect(captured.headers.containsKey('Authorization'), isFalse);
  });
}
