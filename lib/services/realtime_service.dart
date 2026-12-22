import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'api_client.dart';

class RealtimeService {
  RealtimeService({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient.instance;

  static final RealtimeService instance = RealtimeService();

  final ApiClient _apiClient;
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  bool _suppressReconnect = false;

  Stream<Map<String, dynamic>> get events => _events.stream;

  Future<void> connect() async {
    _suppressReconnect = false;
    await disconnect(suppressReconnect: false);
    final token = await _apiClient.getAccessToken();
    if (token == null || token.isEmpty) return;

    final baseUri = Uri.parse(_apiClient.baseUrl);
    final scheme = baseUri.scheme == 'https' ? 'wss' : 'ws';
    final uri = Uri(
      scheme: scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      path: '/ws/notifications/',
      queryParameters: {'token': token},
    );

    try {
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        _handleMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: false,
      );
      _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (_channel != null) _channel!.sink.add('ping');
      });
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _handleMessage(dynamic message) {
    if (message == 'pong') return;
    try {
      final decoded = jsonDecode(message as String);
      if (decoded is Map<String, dynamic>) {
        if (decoded['type'] == 'pong') return;
        _events.add(decoded);
      } else if (decoded is Map) {
        final mapped = decoded.cast<String, dynamic>();
        if (mapped['type'] == 'pong') return;
        _events.add(mapped);
      }
    } catch (_) {
      return;
    }
  }

  void _scheduleReconnect() {
    if (_suppressReconnect) return;
    _subscription?.cancel();
    _subscription = null;
    _pingTimer?.cancel();
    _pingTimer = null;
    _channel = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      unawaited(_refreshAndConnect());
    });
  }

  Future<void> _refreshAndConnect() async {
    try {
      await _apiClient.refreshAccessToken();
    } catch (_) {
      // Continuer avec le jeton actuel si le refresh échoue hors ligne
    }
    await connect();
  }

  Future<void> disconnect({bool suppressReconnect = true}) async {
    _suppressReconnect = suppressReconnect;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _pingTimer?.cancel();
    _pingTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }
}
