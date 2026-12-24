import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/routes.dart';
import 'package:rl_auto_technician/screens/marketplace/marketplace_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  testWidgets('loads backend offers and claims the selected booking',
      (tester) async {
    tester.view.physicalSize = const Size(560, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiClient = _FakeMarketplaceApi();
    await tester.pumpWidget(
      MaterialApp(
        home: MarketplaceScreen(apiClient: apiClient),
        routes: {
          AppRoutes.missions: (_) =>
              const Scaffold(body: Text('Missions screen')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(apiClient.requestedPath, '/api/v1/dispatch/pool/');
    expect(find.text('BK-842'), findsOneWidget);
    expect(find.text('Esthétique complète'), findsOneWidget);
    expect(find.text('Aucune mission disponible'), findsNothing);

    await tester.tap(find.text('Prendre en charge'));
    await tester.pumpAndSettle();

    expect(apiClient.claimedPath, '/api/v1/dispatch/pool/BK-842/claim/');
    expect(find.text('Missions screen'), findsOneWidget);
  });
}

class _FakeMarketplaceApi extends ApiClient {
  _FakeMarketplaceApi()
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  String? requestedPath;
  String? claimedPath;

  @override
  Future<Object?> getJson(String path) async {
    requestedPath = path;
    return {
      'results': [
        {
          'booking_id': 'BK-842',
          'service': {'name': 'Esthétique complète'},
          'vehicle': {'brand': 'BMW', 'model': 'Série 3'},
          'amount': 95,
          'address': {'street': '1420 Rue Sherbrooke O, Montréal'},
        },
      ],
    };
  }

  @override
  Future<Object?> postJson(String path, {Object? body}) async {
    claimedPath = path;
    return null;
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
