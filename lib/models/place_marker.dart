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
      .firstWhere((category) => category.key == key, orElse: () => placeCategories.last)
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
  });

  final String id;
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
  }) {
    return PlaceMarker(
      id: id,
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
}
