// 이 파일의 역할: rosbridge_server WebSocket 연결, advertise, publish, subscribe를 담당합니다.

import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class RosbridgeService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final Set<String> _advertisedTopics = {};
  bool _connected = false;

  bool get isConnected => _connected;

  /// 앱 실행 중 같은 WebSocket 연결을 재사용합니다.
  Future<void> connect(String url, {void Function(String message)? onMessage}) async {
    if (_connected && _channel != null) {
      return;
    }

    try {
      final channel = WebSocketChannel.connect(Uri.parse(url));
      await channel.ready.timeout(const Duration(seconds: 4));
      _channel = channel;
      _connected = true;
      _subscription = channel.stream.listen(
        (event) => onMessage?.call(event.toString()),
        onError: (_) => _connected = false,
        onDone: () => _connected = false,
      );
    } catch (_) {
      _connected = false;
      rethrow;
    }
  }

  /// rosbridge advertise 메시지를 전송합니다.
  Future<void> advertise({
    required String topic,
    required String type,
  }) async {
    if (_advertisedTopics.contains(topic)) {
      return;
    }

    _send({
      'op': 'advertise',
      'topic': topic,
      'type': type,
    });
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
  Future<void> subscribe({
    required String topic,
    required String type,
  }) async {
    _send({
      'op': 'subscribe',
      'topic': topic,
      'type': type,
    });
  }

  void _send(Map<String, Object?> message) {
    final channel = _channel;
    if (!_connected || channel == null) {
      throw StateError('rosbridge WebSocket이 연결되어 있지 않습니다.');
    }
    channel.sink.add(jsonEncode(message));
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    await _channel?.sink.close();
    _subscription = null;
    _channel = null;
    _advertisedTopics.clear();
    _connected = false;
  }

  Future<void> dispose() async {
    await disconnect();
  }
}
