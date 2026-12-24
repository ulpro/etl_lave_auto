import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/routes.dart';
import 'package:rl_auto_technician/screens/mission_detail/mission_detail_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';

void main() {
  testWidgets('displays remote mission details in the HTML-style layout',
      (tester) async {
    final apiClient = _FakeMissionApi();
    final launchedUrls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MissionDetailScreen(
          missionId: 'BK-17',
          detailFuture: Future<Object?>.value({
            'reference': 'BK-17',
            'status': 'assigned',
            'address': {
              'street': '1420 Rue Sherbrooke Ouest',
              'city': 'Montréal',
              'province': 'QC',
              'postalCode': 'H3G 1K4',
              'latitude': '45.5019',
              'longitude': '-73.5674',
            },
          }),
          apiClient: apiClient,
          externalUrlLauncher: (uri) async {
            launchedUrls.add(uri);
            return true;
          },
        ),
        routes: {
          AppRoutes.missionDetail: (_) =>
              const Scaffold(body: Text('Mission actualisée')),
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Détail de la mission'), findsOneWidget);
    expect(find.text('Sophie Martin'), findsOneWidget);
    expect(find.text('BMW Série 3'), findsOneWidget);
    expect(
      find.text(
        '1420 Rue Sherbrooke Ouest, Montréal, QC, H3G 1K4',
      ),
      findsOneWidget,
    );
    expect(find.text('Commencer la mission'), findsOneWidget);

    await tester.tap(find.text("Ouvrir l'itinéraire"));
    await tester.pump();

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text('Ouvrir dans une autre application'), findsOneWidget);

    await tester.tap(find.text('Ouvrir dans une autre application'));
    await tester.pumpAndSettle();

    expect(launchedUrls, hasLength(1));
    expect(launchedUrls.single.toString(), contains('45.5019'));
    expect(launchedUrls.single.toString(), contains('-73.5674'));
  });

  testWidgets('opens the address in another app when GPS is missing',
      (tester) async {
    final launchedUrls = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MissionDetailScreen(
          missionId: 'BK-18',
          detailFuture: Future<Object?>.value({
            'reference': 'BK-18',
            'status': 'assigned',
            'address': {
              'street': '420 Avenue du Mont-Royal Est',
              'city': 'Montréal',
            },
          }),
          externalUrlLauncher: (uri) async {
            launchedUrls.add(uri);
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Ouvrir l'itinéraire"));
    await tester.pumpAndSettle();

    expect(launchedUrls, hasLength(1));
    expect(launchedUrls.single.toString(), contains('420'));
    expect(find.byType(FlutterMap), findsNothing);
  });
}

class _FakeMissionApi extends ApiClient {
  _FakeMissionApi()
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  String? statusPath;

  @override
  Future<Object?> postJson(String path, {Object? body}) async {
    statusPath = path;
    expect(body, isNull);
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
