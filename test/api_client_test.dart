import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  test('requests password reset without requiring an authenticated session',
      () async {
    final client = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/auth/password-reset/');
        expect(request.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(request.body), {'email': 'technician@example.com'});
        return http.Response(
            '{"detail":"If the account exists, we sent a link."}', 200);
      }),
      tokenStore: _MemoryTokenStore(),
      baseUrl: 'http://api.example.test',
    );

    expect(
      await client.requestPasswordReset(email: 'technician@example.com'),
      {'detail': 'If the account exists, we sent a link.'},
    );
  });

  test('skips the ngrok browser warning for requests to an ngrok host',
      () async {
    final client = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.headers['ngrok-skip-browser-warning'], '1');
        return http.Response('{"detail":"ok"}', 200);
      }),
      tokenStore: _MemoryTokenStore(),
      baseUrl: 'https://technician.ngrok-free.dev',
    );

    expect(await client.requestPasswordReset(email: 'tech@example.com'),
        {'detail': 'ok'});
  });

  test('sends credentials to the public token endpoint and stores both tokens',
      () async {
    final tokenStore = _MemoryTokenStore();
    final client = ApiClient(
      httpClient: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/auth/token/');
        expect(jsonDecode(request.body), {
          'email': 'technician@example.com',
          'password': 'secret',
        });
        return http.Response(
          jsonEncode({'access': 'access-token', 'refresh': 'refresh-token'}),
          200,
        );
      }),
      tokenStore: tokenStore,
      baseUrl: 'http://api.example.test',
    );

    await client.signIn(
      email: 'technician@example.com',
      password: 'secret',
    );

    expect(tokenStore.values.values,
        containsAll(['access-token', 'refresh-token']));
  });

  test('refreshes an expired access token once and retries the request',
      () async {
    final tokenStore = _MemoryTokenStore()
      ..values['elt_access_token'] = 'expired'
      ..values['elt_refresh_token'] = 'refresh-token';
    var missionRequestCount = 0;
    final client = ApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/v1/auth/token/refresh/') {
          expect(jsonDecode(request.body), {'refresh': 'refresh-token'});
          return http.Response(
            jsonEncode({'access': 'new-access', 'refresh': 'new-refresh'}),
            200,
          );
        }
        missionRequestCount++;
        if (request.headers['Authorization'] == 'Bearer expired') {
          return http.Response('{"detail":"Expired"}', 401);
        }
        expect(request.headers['Authorization'], 'Bearer new-access');
        return http.Response('{"results":[]}', 200);
      }),
      tokenStore: tokenStore,
      baseUrl: 'http://api.example.test',
    );

    final response = await client.getJson('/api/v1/technician/missions/');

    expect(response, {'results': []});
    expect(missionRequestCount, 2);
    expect(tokenStore.values['elt_access_token'], 'new-access');
    expect(tokenStore.values['elt_refresh_token'], 'new-refresh');
  });
}

class _MemoryTokenStore implements ApiTokenStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
