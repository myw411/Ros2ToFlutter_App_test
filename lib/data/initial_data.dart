// 이 파일의 역할: 앱 실행 직후 사용할 샘플 로봇, 장소, 로그 데이터를 제공합니다.

import '../config/default_config.dart';
import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/place_marker.dart';
import '../models/robot.dart';
import '../models/robot_status.dart';

class InitialData {
  static AppSettings settings() => AppSettings.defaults();

  static List<Robot> robots() {
    final now = DateTime.now();
    return [
      Robot(
        id: DefaultConfig.robotId,
        name: '비카',
        currentLocation: '안내소',
        currentGoal: '없음',
        status: RobotStatus.standby,
        lastSeen: now,
      ),
    ];
  }

  static List<PlaceMarker> places() {
    final now = DateTime.now();
    return [
      PlaceMarker(
        id: 'place_information',
        name: '안내소',
        category: 'information',
        x: 3.42,
        y: 1.85,
        z: 0.0,
        yawDeg: 90.0,
        pixelX: 120.0,
        pixelY: 230.0,
        memo: '1층 안내소',
        updatedAt: now,
      ),
      PlaceMarker(
        id: 'place_restroom',
        name: '화장실',
        category: 'restroom',
        x: 4.85,
        y: 0.80,
        z: 0.0,
        yawDeg: 0.0,
        pixelX: 430.0,
        pixelY: 250.0,
        memo: '',
        updatedAt: now,
      ),
      PlaceMarker(
        id: 'place_room_1',
        name: '방1',
        category: 'room',
        x: 1.50,
        y: 2.30,
        z: 0.0,
        yawDeg: 180.0,
        pixelX: 240.0,
        pixelY: 360.0,
        memo: '',
        updatedAt: now,
      ),
      PlaceMarker(
        id: 'place_room_2',
        name: '방2',
        category: 'room',
        x: 2.20,
        y: 3.10,
        z: 0.0,
        yawDeg: 180.0,
        pixelX: 330.0,
        pixelY: 420.0,
        memo: '',
        updatedAt: now,
      ),
      PlaceMarker(
        id: 'place_charger',
        name: '충전소',
        category: 'charger',
        x: 0.90,
        y: 0.55,
        z: 0.0,
        yawDeg: 270.0,
        pixelX: 90.0,
        pixelY: 500.0,
        memo: '',
        updatedAt: now,
      ),
    ];
  }

  static List<AppLog> logs() {
    final now = DateTime.now();
    return [
      AppLog(
        id: 'log_start',
        type: AppLogType.app,
        title: '앱 시작',
        message: 'VICA Supervisor를 시작했습니다.',
        createdAt: now,
      ),
      AppLog(
        id: 'log_ros_wait',
        type: AppLogType.app,
        title: 'ROS 연결 대기',
        message: 'rosbridge_server 연결을 기다리는 중입니다.',
        createdAt: now,
      ),
      AppLog(
        id: 'log_map_wait',
        type: AppLogType.app,
        title: '지도 서버 연결 대기',
        message: 'HTTP 지도 서버의 auto_map.png 로딩을 기다리는 중입니다.',
        createdAt: now,
      ),
    ];
  }
}
