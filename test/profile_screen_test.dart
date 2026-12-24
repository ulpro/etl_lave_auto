import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/screens/profile/profile_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';
import 'package:rl_auto_technician/theme/app_theme.dart';

void main() {
  testWidgets('affiche les informations reçues du profil connecté',
      (tester) async {
    final apiClient = _FakeProfileApi();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ProfileScreen(apiClient: apiClient),
      ),
    );
    await tester.pumpAndSettle();

    expect(apiClient.requestedPath, '/api/v1/auth/me/');
    expect(find.text('Sophie Martin'), findsOneWidget);
    expect(find.text('sophie@example.ca'), findsOneWidget);
    expect(find.text('514-555-0123'), findsOneWidget);
  });
}

class _FakeProfileApi extends ApiClient {
  _FakeProfileApi()
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  String? requestedPath;

  @override
  Future<Object?> getJson(String path) async {
    requestedPath = path;
    return {
      'user': {
        'first_name': 'Sophie',
        'last_name': 'Martin',
        'email': 'sophie@example.ca',
        'phone': '514-555-0123',
      },
    };
  }
}

class _MemoryTokenStore implements ApiTokenStore {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> delete(String key) async {}
}
