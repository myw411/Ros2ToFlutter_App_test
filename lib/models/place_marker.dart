// 이 파일의 역할: 지도 위에 등록되는 장소와 ROS로 보낼 좌표 데이터를 정의합니다.

import 'dart:math' as math;

class PlaceCategory {
  const PlaceCategory(this.key, this.label);

  final String key;
  final String label;
}

const placeCategories = [
  PlaceCategory('information', '안내소'),
  PlaceCategory('room', '방'),
  PlaceCategory('restroom', '화장실'),
  PlaceCategory('charger', '충전소'),
  PlaceCategory('waiting', '대기 위치'),
  PlaceCategory('danger', '위험구역'),
  PlaceCategory('etc', '기타'),
];

String categoryLabelForKey(String key) {
  return placeCategories
      .firstWhere(
        (category) => category.key == key,
        orElse: () => placeCategories.last,
      )
      .label;
}

class PlaceMarker {
  const PlaceMarker({
    required this.id,
    required this.name,
    required this.category,
    required this.x,
    required this.y,
    required this.z,
    required this.yawDeg,
    required this.pixelX,
    required this.pixelY,
    required this.memo,
    required this.updatedAt,
    this.mapId = '',
  });

  final String id;
  final String mapId;
  final String name;
  final String category;
  final double x;
  final double y;
  final double z;
  final double yawDeg;
  final double pixelX;
  final double pixelY;
  final String memo;
  final DateTime updatedAt;

  double get yawRad => yawDeg * math.pi / 180.0;
  String get categoryLabel => categoryLabelFor(category);

  static String categoryLabelFor(String key) => categoryLabelForKey(key);

  /// ROS2에 저장된 새 형식과 예전 테스트 형식을 모두 PlaceMarker로 변환합니다.
  factory PlaceMarker.fromRosJson(Map<String, dynamic> json) {
    final pose = json['pose'] is Map<String, dynamic>
        ? json['pose'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pixel = json['pixel'] is Map<String, dynamic>
        ? json['pixel'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name = _stringValue(
      json['location_name'] ?? json['name'] ?? json['file_name'],
      fallback: '이름 없음',
    );
    final updatedAtText = _stringValue(
      json['timestamp'] ?? json['updated_at'],
      fallback: '',
    );

    return PlaceMarker(
      id: _stringValue(json['id'] ?? json['file_name'] ?? name, fallback: name),
      mapId: _stringValue(json['map_id'], fallback: ''),
      name: name,
      category: _stringValue(json['category'], fallback: 'etc'),
      x: _doubleValue(pose['x'] ?? json['x']),
      y: _doubleValue(pose['y'] ?? json['y']),
      z: _doubleValue(pose['z'] ?? json['z']),
      yawDeg: _doubleValue(pose['yaw_deg'] ?? pose['yaw'] ?? json['yaw']),
      pixelX: _doubleValue(pixel['x'] ?? json['pixel_x']),
      pixelY: _doubleValue(pixel['y'] ?? json['pixel_y']),
      memo: _stringValue(json['memo'] ?? json['description'], fallback: ''),
      updatedAt: DateTime.tryParse(updatedAtText) ?? DateTime.now(),
    );
  }

  PlaceMarker copyWith({
    String? name,
    String? category,
    double? x,
    double? y,
    double? z,
    double? yawDeg,
    double? pixelX,
    double? pixelY,
    String? memo,
    DateTime? updatedAt,
    String? mapId,
  }) {
    return PlaceMarker(
      id: id,
      mapId: mapId ?? this.mapId,
      name: name ?? this.name,
      category: category ?? this.category,
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      yawDeg: yawDeg ?? this.yawDeg,
      pixelX: pixelX ?? this.pixelX,
      pixelY: pixelY ?? this.pixelY,
      memo: memo ?? this.memo,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static String _stringValue(Object? value, {required String fallback}) {
    if (value == null) {
      return fallback;
    }
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  static double _doubleValue(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}
