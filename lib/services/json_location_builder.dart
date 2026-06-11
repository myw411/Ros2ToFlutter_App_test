// 이 파일의 역할: 장소 모델을 /save_location으로 보낼 JSON 문자열로 변환합니다.

import 'dart:convert';

import '../models/app_settings.dart';
import '../models/place_marker.dart';

class JsonLocationBuilder {
  /// ROS2 save_location_node가 std_msgs/String.data에서 읽을 JSON 문자열을 만듭니다.
  static String build({
    required PlaceMarker place,
    required AppSettings settings,
    required String robotId,
  }) {
    final payload = {
      'map_id': settings.mapId,
      'location_name': place.name,
      'category': place.category,
      'pose': {
        'x': _round(place.x),
        'y': _round(place.y),
        'z': _round(place.z),
        'yaw': _round(place.yawDeg),
        'yaw_deg': _round(place.yawDeg),
        'yaw_rad': _round(place.yawRad),
      },
      'pixel': {
        'x': _round(place.pixelX),
        'y': _round(place.pixelY),
      },
      'robot_id': robotId,
      'updated_by': settings.adminName,
      'timestamp': DateTime.now().toIso8601String(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static double _round(double value) => double.parse(value.toStringAsFixed(4));
}
