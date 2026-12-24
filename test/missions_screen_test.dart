import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/screens/missions/missions_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  testWidgets('affiche les missions renvoyées par le backend', (tester) async {
    tester.view.physicalSize = const Size(560, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiClient = _FakeMissionsApi();
    await tester.pumpWidget(
      MaterialApp(home: MissionsScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(apiClient.requestedPath, '/api/v1/technician/missions/');
    expect(find.text('BK-842'), findsOneWidget);
    expect(find.text('Sophie Martin'), findsOneWidget);
    expect(find.text('BMW Série 3 · Esthétique complète'), findsOneWidget);
    expect(find.text('En cours'), findsNWidgets(2));
  });
}

class _FakeMissionsApi extends ApiClient {
  _FakeMissionsApi()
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
      'results': [
        {
          'reference': 'BK-842',
          'status': 'in_progress',
          'client': {'fullName': 'Sophie Martin'},
          'vehicle': {'brand': 'BMW', 'model': 'Série 3'},
          'service': {'name': 'Esthétique complète'},
          'amount': 95,
          'scheduledAt': '2026-12-17T14:00:00Z',
          'address': {'street': '1420 Rue Sherbrooke O, Montréal'},
        },
      ],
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
