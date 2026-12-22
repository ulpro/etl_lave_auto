import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/screens/dashboard_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  testWidgets('shows the signed-in profile and data from dashboard APIs',
      (tester) async {
    final apiClient = _FakeDashboardApi();
    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bonjour, Sophie Martin 👋'), findsOneWidget);
    expect(find.text('BK-123'), findsWidgets);
    expect(find.text('Client : Sophie Martin'), findsOneWidget);
    expect(find.text('189.00 \$'), findsOneWidget);
    expect(
      apiClient.requestedPaths,
      containsAll([
        '/api/v1/technician/dashboard/',
        '/api/v1/auth/me/',
        '/api/v1/technician/missions/',
        '/api/v1/technician/finances/',
      ]),
    );
  });

  testWidgets('keeps mission data visible when dashboard indicators fail',
      (tester) async {
    final apiClient = _FakeDashboardApi(failDashboard: true);
    await tester.pumpWidget(
      MaterialApp(home: DashboardScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(find.text('BK-123'), findsWidgets);
    expect(find.text('Mission en cours'), findsOneWidget);
    expect(find.textContaining('Dashboard indisponible'), findsNothing);
  });
}

class _FakeDashboardApi extends ApiClient {
  _FakeDashboardApi({this.failDashboard = false})
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  final bool failDashboard;
  final List<String> requestedPaths = [];

  @override
  Future<Object?> getJson(String path) async {
    requestedPaths.add(path);
    if (path == '/api/v1/technician/dashboard/' && failDashboard) {
      throw const ApiException('Dashboard indisponible');
    }
    return switch (path) {
      '/api/v1/technician/dashboard/' => {
          'completed_missions': 4,
        },
      '/api/v1/auth/me/' => {
          'first_name': 'Sophie',
          'last_name': 'Martin',
        },
      '/api/v1/technician/missions/' => {
          'results': [
            {
              'reference': 'BK-123',
              'status': 'in_progress',
              'client': {'fullName': 'Sophie Martin'},
              'vehicle': {'brand': 'BMW', 'model': 'Série 3'},
              'service': {'name': 'Lavage complet'},
            },
            {'reference': 'BK-122', 'status': 'completed'},
          ],
        },
      '/api/v1/technician/finances/' => {
          'today_earnings': 189.0,
          'today_tips': 24.0,
        },
      _ => throw StateError('Unexpected endpoint: $path'),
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
