// 이 파일의 역할: 지도 URL, rosbridge URL, 지도 좌표 보정값 같은 앱 설정을 정의합니다.

import '../config/default_config.dart';

class AppSettings {
  const AppSettings({
    required this.mapUrl,
    required this.rosbridgeUrl,
    required this.mapId,
    required this.adminName,
    required this.mapResolution,
    required this.mapOriginX,
    required this.mapOriginY,
    required this.originalMapWidth,
    required this.originalMapHeight,
    required this.uiMapWidth,
    required this.uiMapHeight,
  });

  factory AppSettings.defaults() {
    return const AppSettings(
      mapUrl: DefaultConfig.mapUrl,
      rosbridgeUrl: DefaultConfig.rosbridgeUrl,
      mapId: DefaultConfig.mapId,
      adminName: DefaultConfig.adminName,
      mapResolution: DefaultConfig.mapResolution,
      mapOriginX: DefaultConfig.mapOriginX,
      mapOriginY: DefaultConfig.mapOriginY,
      originalMapWidth: DefaultConfig.originalMapWidth,
      originalMapHeight: DefaultConfig.originalMapHeight,
      uiMapWidth: DefaultConfig.uiMapWidth,
      uiMapHeight: DefaultConfig.uiMapHeight,
    );
  }

  final String mapUrl;
  final String rosbridgeUrl;
  final String mapId;
  final String adminName;
  final double mapResolution;
  final double mapOriginX;
  final double mapOriginY;
  final double originalMapWidth;
  final double originalMapHeight;
  final double uiMapWidth;
  final double uiMapHeight;

  AppSettings copyWith({
    String? mapUrl,
    String? rosbridgeUrl,
    String? mapId,
    String? adminName,
    double? mapResolution,
    double? mapOriginX,
    double? mapOriginY,
    double? originalMapWidth,
    double? originalMapHeight,
  }) {
    return AppSettings(
      mapUrl: mapUrl ?? this.mapUrl,
      rosbridgeUrl: rosbridgeUrl ?? this.rosbridgeUrl,
      mapId: mapId ?? this.mapId,
      adminName: adminName ?? this.adminName,
      mapResolution: mapResolution ?? this.mapResolution,
      mapOriginX: mapOriginX ?? this.mapOriginX,
      mapOriginY: mapOriginY ?? this.mapOriginY,
      originalMapWidth: originalMapWidth ?? this.originalMapWidth,
      originalMapHeight: originalMapHeight ?? this.originalMapHeight,
      uiMapWidth: uiMapWidth,
      uiMapHeight: uiMapHeight,
    );
  }
}
