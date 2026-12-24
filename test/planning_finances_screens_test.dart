import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/screens/finances/finances_screen.dart';
import 'package:rl_auto_technician/screens/planning/planning_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  testWidgets('loads the planning list from the technician missions API',
      (tester) async {
    final apiClient = _FakeBackendApi();
    await tester.pumpWidget(
      MaterialApp(home: PlanningScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(apiClient.requestedPaths, ['/api/v1/technician/missions/']);
    expect(find.text('BK-17'), findsOneWidget);
  });

  testWidgets('loads financial summary, invoices, and payouts from the API',
      (tester) async {
    final apiClient = _FakeBackendApi();
    await tester.pumpWidget(
      MaterialApp(home: FinancesScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(
      apiClient.requestedPaths,
      containsAll([
        '/api/v1/technician/finances/',
        '/api/v1/technician/invoices/',
        '/api/v1/technician/payouts/',
      ]),
    );
    expect(find.text('482.75 \$ CAD'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('INV-123'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('INV-123'), findsOneWidget);
  });
}

class _FakeBackendApi extends ApiClient {
  _FakeBackendApi()
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  final List<String> requestedPaths = [];

  @override
  Future<Object?> getJson(String path) async {
    requestedPaths.add(path);
    return switch (path) {
      '/api/v1/technician/missions/' => {
          'results': [
            {'reference': 'BK-17', 'status': 'assigned'},
          ],
        },
      '/api/v1/technician/finances/' => {'available_balance': 482.75},
      '/api/v1/technician/invoices/' => {
          'results': [
            {'invoice_number': 'INV-123'},
          ],
        },
      '/api/v1/technician/payouts/' => {
          'results': [
            {'status': 'paid'},
          ],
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
