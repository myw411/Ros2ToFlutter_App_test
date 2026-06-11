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
  });

  final String id;
  final String name;
  final String currentLocation;
  final String currentGoal;
  final RobotStatus status;
  final DateTime lastSeen;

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
    );
  }
}
