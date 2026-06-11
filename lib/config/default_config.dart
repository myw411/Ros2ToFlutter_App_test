// 이 파일의 역할: Android Emulator와 실제 로봇 네트워크에서 바꿔 쓸 기본 설정값을 모읍니다.

class DefaultConfig {
  static const appName = 'VICA Supervisor';
  static const mapUrl = 'http://10.0.2.2:8080/auto_map.png?v=1';
  static const rosbridgeUrl = 'ws://10.0.2.2:9090';
  static const mapId = 'building_1_floor_1';
  static const adminName = 'admin';
  static const robotId = 'vica_01';

  static const mapResolution = 0.05;
  static const mapOriginX = -1.27;
  static const mapOriginY = -2.44;
  static const originalMapWidth = 125.0;
  static const originalMapHeight = 116.0;
  static const uiMapWidth = 640.0;
  static const uiMapHeight = 640.0;
}
