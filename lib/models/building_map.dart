// 이 파일의 역할: ROS2에 저장된 여러 지도 중 앱에서 선택할 지도 정보를 정의합니다.

import '../config/default_config.dart';

class BuildingMap {
  const BuildingMap({
    required this.id,
    required this.name,
    required this.mapUrl,
    required this.resolution,
    required this.originX,
    required this.originY,
    required this.width,
    required this.height,
  });

  factory BuildingMap.defaults() {
    return const BuildingMap(
      id: DefaultConfig.mapId,
      name: '기본 지도',
      mapUrl: DefaultConfig.mapUrl,
      resolution: DefaultConfig.mapResolution,
      originX: DefaultConfig.mapOriginX,
      originY: DefaultConfig.mapOriginY,
      width: DefaultConfig.originalMapWidth,
      height: DefaultConfig.originalMapHeight,
    );
  }

  factory BuildingMap.fromRosJson(Map<String, dynamic> json) {
    return BuildingMap(
      id: _stringValue(
        json['map_id'] ?? json['id'],
        fallback: DefaultConfig.mapId,
      ),
      name: _stringValue(
        json['name'] ?? json['label'] ?? json['map_id'],
        fallback: '지도',
      ),
      mapUrl: _stringValue(
        json['map_url'] ?? json['url'],
        fallback: DefaultConfig.mapUrl,
      ),
      resolution: _doubleValue(
        json['resolution'],
        fallback: DefaultConfig.mapResolution,
      ),
      originX: _doubleValue(
        json['origin_x'],
        fallback: DefaultConfig.mapOriginX,
      ),
      originY: _doubleValue(
        json['origin_y'],
        fallback: DefaultConfig.mapOriginY,
      ),
      width: _doubleValue(
        json['width'],
        fallback: DefaultConfig.originalMapWidth,
      ),
      height: _doubleValue(
        json['height'],
        fallback: DefaultConfig.originalMapHeight,
      ),
    );
  }

  final String id;
  final String name;
  final String mapUrl;
  final double resolution;
  final double originX;
  final double originY;
  final double width;
  final double height;

  static String _stringValue(Object? value, {required String fallback}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  static double _doubleValue(Object? value, {required double fallback}) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
