// 이 파일의 역할: 관리자 앱에서 표시하고 제어 요청을 보낼 로봇 모델을 정의합니다.

import 'robot_status.dart';

class Robot {
  const Robot({
    required this.id,
    required this.name,
    required this.currentLocation,
    required this.currentGoal,
    required this.status,
    required this.lastSeen,
    this.isPlaceholder = false,
  });

  final String id;
  final String name;
  final String currentLocation;
  final String currentGoal;
  final RobotStatus status;
  final DateTime lastSeen;
  final bool isPlaceholder;

  factory Robot.waiting() {
    return Robot(
      id: 'robot_status_waiting',
      name: '로봇 상태 수신 대기',
      currentLocation: '수신 대기',
      currentGoal: '없음',
      status: RobotStatus.standby,
      lastSeen: DateTime.now(),
      isPlaceholder: true,
    );
  }

  factory Robot.fromStatusJson(Map<String, dynamic> json) {
    final statusText = (json['status'] ?? 'standby').toString();
    return Robot(
      id: (json['robot_id'] ?? json['id'] ?? 'vica_01').toString(),
      name: (json['robot_name'] ?? json['name'] ?? '비카').toString(),
      currentLocation: (json['current_location'] ?? '알 수 없음').toString(),
      currentGoal: (json['current_goal'] ?? '없음').toString(),
      status: _statusFromText(statusText),
      lastSeen:
          DateTime.tryParse(
            (json['last_seen'] ?? json['timestamp'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }

  Robot copyWith({
    String? currentLocation,
    String? currentGoal,
    RobotStatus? status,
    DateTime? lastSeen,
  }) {
    return Robot(
      id: id,
      name: name,
      currentLocation: currentLocation ?? this.currentLocation,
      currentGoal: currentGoal ?? this.currentGoal,
      status: status ?? this.status,
      lastSeen: lastSeen ?? this.lastSeen,
      isPlaceholder: isPlaceholder,
    );
  }

  static RobotStatus _statusFromText(String value) {
    switch (value) {
      case 'moving':
      case '이동 중':
        return RobotStatus.moving;
      case 'guiding':
      case '안내 중':
        return RobotStatus.guiding;
      case 'charging':
      case '충전 중':
        return RobotStatus.charging;
      case 'error':
      case '오류':
        return RobotStatus.error;
      case 'emergency_stop':
      case 'emergencyStopped':
      case '긴급정지':
        return RobotStatus.emergencyStopped;
      case 'standby':
      case '대기':
      default:
        return RobotStatus.standby;
    }
  }
}
