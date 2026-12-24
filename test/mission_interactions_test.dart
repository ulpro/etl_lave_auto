import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rl_auto_technician/services/api_client.dart';
import 'package:rl_auto_technician/screens/field_photos/field_photos_screen.dart';
import 'package:rl_auto_technician/screens/notifications/notifications_screen.dart';

void main() {
  testWidgets('captures a photo and displays it in the selected category',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    ImageSource? requestedSource;
    await tester.pumpWidget(
      MaterialApp(
        home: FieldPhotosScreen(
          pickImage: (source) async {
            requestedSource = source;
            return XFile.fromData(
              Uint8List.fromList(_samplePng),
              name: 'photo.png',
              mimeType: 'image/png',
            );
          },
        ),
      ),
    );

    final inspectionCard = find.ancestor(
      of: find.text('INSPECTION'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: inspectionCard, matching: find.text('Caméra')),
    );
    await tester.pumpAndSettle();

    expect(requestedSource, ImageSource.camera);
    expect(find.descendant(of: inspectionCard, matching: find.text('1 photo')),
        findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    // Suppression de la photo ajoutée
    await tester.tap(
      find.descendant(of: inspectionCard, matching: find.byIcon(Icons.close)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(find.descendant(of: inspectionCard, matching: find.text('0 photos')),
        findsOneWidget);
  });

  testWidgets('photos terrain sans overflow sur petit écran et grande police',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(320, 568),
          textScaler: TextScaler.linear(1.5),
        ),
        child: MaterialApp(home: FieldPhotosScreen()),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('marks backend notifications read and reloads their state',
      (tester) async {
    final apiClient = _FakeNotificationApi();
    await tester.pumpWidget(
      MaterialApp(home: NotificationsScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNWidgets(2));
    await tester.tap(find.text('Tout marquer comme lu'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.circle), findsNothing);
    expect(apiClient.markedIds, containsAll(['mission-1', 'mission-2']));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(home: NotificationsScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.circle), findsNothing);
  });

  testWidgets('shows every notification returned by the backend',
      (tester) async {
    final apiClient = _FakeNotificationApi(notificationCount: 5);
    await tester.pumpWidget(
      MaterialApp(home: NotificationsScreen(apiClient: apiClient)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mission 5'), findsOneWidget);
    expect(find.byType(ListTile), findsNWidgets(5));
  });
}

class _FakeNotificationApi extends ApiClient {
  _FakeNotificationApi({int notificationCount = 2})
      : _notifications = List.generate(
          notificationCount,
          (index) => {
            'id': 'mission-${index + 1}',
            'title': 'Mission ${index + 1}',
            'type': 'mission',
            'message': 'Notification ${index + 1}.',
            'is_read': false,
          },
        ),
        super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  final List<Map<String, Object>> _notifications;
  final markedIds = <String>[];

  @override
  Future<Object?> getJson(String path) async => {'results': _notifications};

  @override
  Future<Object?> postJson(String path, {Object? body}) async {
    final id = path.split('/')[4];
    markedIds.add(id);
    final notification = _notifications.firstWhere((item) => item['id'] == id);
    notification['is_read'] = true;
    return {'ok': true};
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

const _samplePng = <int>[
  137,
  80,
  78,
  71,
  13,
  10,
  26,
  10,
  0,
  0,
  0,
  13,
  73,
  72,
  68,
  82,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  1,
  8,
  6,
  0,
  0,
  0,
  31,
  21,
  196,
  137,
  0,
  0,
  0,
  13,
  73,
  68,
  65,
  84,
  8,
  215,
  99,
  248,
  207,
  192,
  240,
  31,
  0,
  5,
  0,
  1,
  255,
  137,
  153,
  61,
  29,
  0,
  0,
  0,
  0,
  73,
  69,
  78,
  68,
  174,
  66,
  96,
  130,
];
