// 이 파일의 역할: HTTP 지도 이미지를 표시하고 지도 터치/핀 선택을 처리합니다.

import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/place_marker.dart';
import '../services/coordinate_transformer.dart';
import 'place_marker_widget.dart';

class MapViewer extends StatefulWidget {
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
    this.markerStyle = MapMarkerStyle.pin,
    this.allowMapTap = true,
  });

  final AppSettings settings;
  final List<PlaceMarker> places;
  final PlaceMarker? selectedPlace;
  final int refreshSeed;
  final ValueChanged<MapTouchResult> onMapTap;
  final ValueChanged<PlaceMarker> onMarkerTap;
  final ValueChanged<bool> onMapLoadStateChanged;
  final VoidCallback onOutsideTap;
  final MapMarkerStyle markerStyle;
  final bool allowMapTap;

  @override
  State<MapViewer> createState() => _MapViewerState();
}

class _MapViewerState extends State<MapViewer> {
  String? _reportedLoadUrl;
  bool? _reportedLoadState;

  @override
  void didUpdateWidget(covariant MapViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.mapUrl != widget.settings.mapUrl ||
        oldWidget.refreshSeed != widget.refreshSeed) {
      _reportedLoadUrl = null;
      _reportedLoadState = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final transformer = CoordinateTransformer(widget.settings);
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxSize = Size(constraints.maxWidth, constraints.maxHeight);
          final pixelRatio = MediaQuery.devicePixelRatioOf(context);
          final cacheWidth = (boxSize.width * pixelRatio).round();
          final cacheHeight = (boxSize.height * pixelRatio).round();
          final imageUrl = _cacheBustedUrl(
            widget.settings.mapUrl,
            widget.refreshSeed,
          );
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) {
              if (!widget.allowMapTap) {
                return;
              }
              final result = transformer.fromLocalPosition(
                details.localPosition,
                boxSize,
              );
              if (result == null) {
                widget.onOutsideTap();
                return;
              }
              widget.onMapTap(result);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: const Color(0xFFE2E8F0)),
                  Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    cacheWidth: cacheWidth > 0 ? cacheWidth : null,
                    cacheHeight: cacheHeight > 0 ? cacheHeight : null,
                    filterQuality: FilterQuality.medium,
                    frameBuilder:
                        (context, child, frame, wasSynchronouslyLoaded) {
                          if (frame != null || wasSynchronouslyLoaded) {
                            _reportLoadState(imageUrl, true);
                          }
                          return child;
                        },
                    errorBuilder: (context, error, stackTrace) {
                      _reportLoadState(imageUrl, false);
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
                  for (final place in widget.places)
                    _PositionedMarker(
                      offset: transformer.markerOffset(
                        place.pixelX,
                        place.pixelY,
                        boxSize,
                      ),
                      place: place,
                      selected: widget.selectedPlace?.id == place.id,
                      onTap: () => widget.onMarkerTap(place),
                      style: widget.markerStyle,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _reportLoadState(String imageUrl, bool ready) {
    if (_reportedLoadUrl == imageUrl && _reportedLoadState == ready) {
      return;
    }
    _reportedLoadUrl = imageUrl;
    _reportedLoadState = ready;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      widget.onMapLoadStateChanged(ready);
    });
  }

  static String _cacheBustedUrl(String url, int seed) {
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}refresh=$seed';
  }
}

enum MapMarkerStyle { pin, compactPin, dot }

class _PositionedMarker extends StatelessWidget {
  const _PositionedMarker({
    required this.offset,
    required this.place,
    required this.selected,
    required this.onTap,
    required this.style,
  });

  final Offset offset;
  final PlaceMarker place;
  final bool selected;
  final VoidCallback onTap;
  final MapMarkerStyle style;

  @override
  Widget build(BuildContext context) {
    if (style == MapMarkerStyle.dot) {
      return Positioned(
        left: offset.dx - 5,
        top: offset.dy - 5,
        child: _MapDot(selected: selected, onTap: onTap),
      );
    }

    final leftOffset = style == MapMarkerStyle.compactPin ? 18.0 : 34.0;
    final topOffset = style == MapMarkerStyle.compactPin ? 30.0 : 46.0;
    return Positioned(
      left: offset.dx - leftOffset,
      top: offset.dy - topOffset,
      child: PlaceMarkerWidget(
        label: place.name,
        selected: selected,
        compact: style == MapMarkerStyle.compactPin,
        onTap: onTap,
      ),
    );
  }
}

class _MapDot extends StatelessWidget {
  const _MapDot({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: selected ? 14 : 10,
        height: selected ? 14 : 10,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEF4444) : const Color(0xFF1E3A8A),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}
