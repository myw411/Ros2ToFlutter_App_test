// 이 파일의 역할: rosbridge_server WebSocket 연결, advertise, publish, subscribe를 담당합니다.

import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class RosbridgeService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final Set<String> _advertisedTopics = {};
  final Set<String> _subscribedTopics = {};
  Future<void>? _connectFuture;
  bool _connected = false;
  String? _connectedUrl;

  bool get isConnected => _connected;

  /// 앱 실행 중 같은 WebSocket 연결을 재사용합니다.
  Future<void> connect(
    String url, {
    void Function(String message)? onMessage,
  }) async {
    if (_connected && _channel != null && _connectedUrl == url) {
      return;
    }
    final connecting = _connectFuture;
    if (connecting != null) {
      await connecting;
      return;
    }

    _connectFuture = _connect(url, onMessage: onMessage);
    try {
      await _connectFuture;
    } finally {
      _connectFuture = null;
    }
  }

  Future<void> _connect(
    String url, {
    void Function(String message)? onMessage,
  }) async {
    try {
      await _closeStaleConnection();
      final channel = WebSocketChannel.connect(Uri.parse(url));
      await channel.ready.timeout(const Duration(seconds: 4));
      _channel = channel;
      _connected = true;
      _connectedUrl = url;
      _subscription = channel.stream.listen(
        (event) => onMessage?.call(event.toString()),
        onError: (_) => _markDisconnected(),
        onDone: _markDisconnected,
      );
    } catch (_) {
      _markDisconnected();
      rethrow;
    }
  }

  /// rosbridge advertise 메시지를 전송합니다.
  Future<void> advertise({required String topic, required String type}) async {
    if (_advertisedTopics.contains(topic)) {
      return;
    }

    _send({'op': 'advertise', 'topic': topic, 'type': type});
    _advertisedTopics.add(topic);
  }

  /// std_msgs/String 형식으로 JSON 문자열을 publish합니다.
  Future<void> publishString({
    required String topic,
    required String data,
  }) async {
    await advertise(topic: topic, type: 'std_msgs/String');
    _send({
      'op': 'publish',
      'topic': topic,
      'msg': {'data': data},
    });
  }

  /// 아직 ROS2 노드가 없어도 앱이 중단되지 않도록 구독 요청만 안전하게 보냅니다.
  Future<void> subscribe({required String topic, required String type}) async {
    if (_subscribedTopics.contains(topic)) {
      return;
    }
    _send({'op': 'subscribe', 'topic': topic, 'type': type});
    _subscribedTopics.add(topic);
  }

  void _send(Map<String, Object?> message) {
    final channel = _channel;
    if (!_connected || channel == null) {
      throw StateError('rosbridge WebSocket이 연결되어 있지 않습니다.');
    }
    channel.sink.add(jsonEncode(message));
  }

  Future<void> disconnect() async {
    await _closeStaleConnection();
    _markDisconnected();
  }

  Future<void> _closeStaleConnection() async {
    final subscription = _subscription;
    final channel = _channel;

    _subscription = null;
    _channel = null;

    await subscription?.cancel();
    await channel?.sink.close();
  }

  void _markDisconnected() {
    _connected = false;
    _advertisedTopics.clear();
    _subscribedTopics.clear();
    _connectedUrl = null;
  }

  Future<void> dispose() async {
    await disconnect();
  }
}
