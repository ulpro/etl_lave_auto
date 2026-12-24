import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rl_auto_technician/screens/documents/documents_screen.dart';
import 'package:rl_auto_technician/services/api_client.dart';
import 'package:rl_auto_technician/services/realtime_service.dart';
import 'package:rl_auto_technician/theme/app_theme.dart';

void main() {
  testWidgets('affiche une liste de documents sans erreur de layout',
      (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final apiClient = _FakeDocumentsApi([
      for (var index = 0; index < 12; index++)
        {
          'id': '$index',
          'documentType': 'Document ${index + 1}',
          'status': 'PENDING',
          'originalFilename': 'document_${index + 1}.pdf',
          'filePath': 'https://example.test/document_$index.pdf',
        },
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DocumentsScreen(
          apiClient: apiClient,
          realtimeService: RealtimeService(apiClient: apiClient),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mes documents'), findsOneWidget);
    expect(find.text('Document 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeDocumentsApi extends ApiClient {
  _FakeDocumentsApi(this.documents)
      : super(
          httpClient: MockClient((_) async => http.Response('{}', 200)),
          tokenStore: _MemoryTokenStore(),
          baseUrl: 'http://api.example.test',
        );

  final List<Map<String, dynamic>> documents;

  @override
  Future<Object?> getJson(String path) async {
    if (path != '/api/v1/technician/documents/') {
      throw StateError('Unexpected endpoint: $path');
    }
    return documents;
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
