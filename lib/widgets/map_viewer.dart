// 이 파일의 역할: HTTP 지도 이미지를 표시하고 지도 터치/핀 선택을 처리합니다.

import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/place_marker.dart';
import '../services/coordinate_transformer.dart';
import 'place_marker_widget.dart';

class MapViewer extends StatelessWidget {
  const MapViewer({
    super.key,
    required this.settings,
    required this.places,
    required this.selectedPlace,
    required this.refreshSeed,
    required this.onMapTap,
    required this.onMarkerTap,
    required this.onMapLoadStateChanged,
    required this.onOutsideTap,
  });

  final AppSettings settings;
  final List<PlaceMarker> places;
  final PlaceMarker? selectedPlace;
  final int refreshSeed;
  final ValueChanged<MapTouchResult> onMapTap;
  final ValueChanged<PlaceMarker> onMarkerTap;
  final ValueChanged<bool> onMapLoadStateChanged;
  final VoidCallback onOutsideTap;

  @override
  Widget build(BuildContext context) {
    final transformer = CoordinateTransformer(settings);
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxSize = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              final result = transformer.fromLocalPosition(details.localPosition, boxSize);
              if (result == null) {
                onOutsideTap();
                return;
              }
              onMapTap(result);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: const Color(0xFFE2E8F0)),
                  Image.network(
                    _cacheBustedUrl(settings.mapUrl, refreshSeed),
                    fit: BoxFit.contain,
                    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                      if (frame != null || wasSynchronouslyLoaded) {
                        WidgetsBinding.instance.addPostFrameCallback((_) => onMapLoadStateChanged(true));
                      }
                      return child;
                    },
                    errorBuilder: (context, error, stackTrace) {
                      WidgetsBinding.instance.addPostFrameCallback((_) => onMapLoadStateChanged(false));
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            '지도 이미지를 불러올 수 없습니다. HTTP 서버와 주소를 확인하세요.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      );
                    },
                  ),
                  for (final place in places)
                    _PositionedMarker(
                      offset: transformer.markerOffset(place.pixelX, place.pixelY, boxSize),
                      place: place,
                      selected: selectedPlace?.id == place.id,
                      onTap: () => onMarkerTap(place),
                    ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.map_outlined, color: Color(0xFF1E3A8A)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(settings.mapId, style: const TextStyle(fontWeight: FontWeight.w800))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _cacheBustedUrl(String url, int seed) {
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}refresh=$seed';
  }
}

class _PositionedMarker extends StatelessWidget {
  const _PositionedMarker({
    required this.offset,
    required this.place,
    required this.selected,
    required this.onTap,
  });

  final Offset offset;
  final PlaceMarker place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: offset.dx - 34,
      top: offset.dy - 46,
      child: PlaceMarkerWidget(
        label: place.name,
        selected: selected,
        onTap: onTap,
      ),
    );
  }
}
