// 이 파일의 역할: Flutter 터치 좌표를 ROS map 좌표계 meter 단위 좌표로 변환합니다.

import 'dart:ui';

import '../models/app_settings.dart';

class MapTouchResult {
  const MapTouchResult({
    required this.pixelX,
    required this.pixelY,
    required this.mapX,
    required this.mapY,
    required this.imageRect,
  });

  final double pixelX;
  final double pixelY;
  final double mapX;
  final double mapY;
  final Rect imageRect;
}

class CoordinateTransformer {
  const CoordinateTransformer(this.settings);

  final AppSettings settings;

  /// BoxFit.contain으로 실제 이미지가 그려진 영역을 계산합니다.
  Rect imageRectFor(Size boxSize) {
    final imageRatio = settings.originalMapWidth / settings.originalMapHeight;
    final boxRatio = boxSize.width / boxSize.height;

    if (boxRatio > imageRatio) {
      final height = boxSize.height;
      final width = height * imageRatio;
      final left = (boxSize.width - width) / 2;
      return Rect.fromLTWH(left, 0, width, height);
    }

    final width = boxSize.width;
    final height = width / imageRatio;
    final top = (boxSize.height - height) / 2;
    return Rect.fromLTWH(0, top, width, height);
  }

  /// 지도 여백을 제외한 터치만 ROS 좌표로 변환합니다.
  MapTouchResult? fromLocalPosition(Offset localPosition, Size boxSize) {
    final rect = imageRectFor(boxSize);
    if (!rect.contains(localPosition)) {
      return null;
    }

    final relativeX = localPosition.dx - rect.left;
    final relativeY = localPosition.dy - rect.top;
    final pixelX = relativeX / rect.width * settings.originalMapWidth;
    final pixelY = relativeY / rect.height * settings.originalMapHeight;
    final mapX = settings.mapOriginX + pixelX * settings.mapResolution;
    final flippedY = settings.originalMapHeight - pixelY;
    final mapY = settings.mapOriginY + flippedY * settings.mapResolution;

    return MapTouchResult(
      pixelX: pixelX,
      pixelY: pixelY,
      mapX: mapX,
      mapY: mapY,
      imageRect: rect,
    );
  }

  /// 저장된 원본 픽셀 좌표를 현재 화면 위치로 되돌려 핀을 배치합니다.
  Offset markerOffset(double pixelX, double pixelY, Size boxSize) {
    final rect = imageRectFor(boxSize);
    return Offset(
      rect.left + pixelX / settings.originalMapWidth * rect.width,
      rect.top + pixelY / settings.originalMapHeight * rect.height,
    );
  }
}
