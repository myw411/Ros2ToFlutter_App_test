// 이 파일의 역할: 알림 및 로그 화면에 표시할 이벤트 모델을 정의합니다.

enum AppLogType {
  app,
  locationSaved,
  locationUpdated,
  locationDeleted,
  rosSuccess,
  rosFailure,
  emergencyStop,
  robotDisconnected,
  statusChanged,
}

extension AppLogTypeText on AppLogType {
  String get label {
    switch (this) {
      case AppLogType.app:
        return '앱';
      case AppLogType.locationSaved:
        return '좌표 등록';
      case AppLogType.locationUpdated:
        return '좌표 수정';
      case AppLogType.locationDeleted:
        return '좌표 삭제';
      case AppLogType.rosSuccess:
        return 'ROS 전송 성공';
      case AppLogType.rosFailure:
        return 'ROS 전송 실패';
      case AppLogType.emergencyStop:
        return '긴급 정지';
      case AppLogType.robotDisconnected:
        return '로봇 연결 끊김';
      case AppLogType.statusChanged:
        return '상태 변경';
    }
  }
}

class AppLog {
  const AppLog({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final AppLogType type;
  final String title;
  final String message;
  final DateTime createdAt;
}
