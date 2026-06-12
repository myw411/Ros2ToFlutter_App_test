// 이 파일의 역할: 앱 실행 직후 사용할 샘플 로봇, 장소, 로그 데이터를 제공합니다.

import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/robot.dart';

class InitialData {
  static AppSettings settings() => AppSettings.defaults();

  static List<Robot> robots() {
    return [Robot.waiting()];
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
