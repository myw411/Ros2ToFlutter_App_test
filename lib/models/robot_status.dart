// 이 파일의 역할: 로봇 상태값과 화면 표시 정보를 정의합니다.

import 'package:flutter/material.dart';

enum RobotStatus {
  standby,
  moving,
  guiding,
  charging,
  error,
  emergencyStopped,
}

extension RobotStatusText on RobotStatus {
  String get label {
    switch (this) {
      case RobotStatus.standby:
        return '대기';
      case RobotStatus.moving:
        return '이동 중';
      case RobotStatus.guiding:
        return '안내 중';
      case RobotStatus.charging:
        return '충전 중';
      case RobotStatus.error:
        return '오류';
      case RobotStatus.emergencyStopped:
        return '긴급정지';
    }
  }

  Color get color {
    switch (this) {
      case RobotStatus.standby:
        return const Color(0xFF2563EB);
      case RobotStatus.moving:
      case RobotStatus.guiding:
        return const Color(0xFF16A34A);
      case RobotStatus.charging:
        return const Color(0xFF7C3AED);
      case RobotStatus.error:
        return const Color(0xFFEF4444);
      case RobotStatus.emergencyStopped:
        return const Color(0xFF991B1B);
    }
  }
}
