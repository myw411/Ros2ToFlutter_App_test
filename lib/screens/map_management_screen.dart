// 이 파일의 역할: 선택한 ROS2 지도 위에 새 장소를 등록하고 저장 요청을 보냅니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../models/building_map.dart';
import '../models/place_marker.dart';
import '../services/coordinate_transformer.dart';
import '../state/app_state.dart';
import '../widgets/map_viewer.dart';
import '../widgets/place_edit_dialog.dart';

class MapManagementScreen extends StatefulWidget {
  const MapManagementScreen({super.key});

  @override
  State<MapManagementScreen> createState() => _MapManagementScreenState();
}

class _MapManagementScreenState extends State<MapManagementScreen> {
  int _refreshSeed = 1;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 980;
        final mapPanel = _MapPanel(
          refreshSeed: _refreshSeed,
          onRefresh: () => setState(() => _refreshSeed++),
          onTapResult: _openNewPlaceDialog,
        );
        final sidePanel = _SidePanel(onEdit: _editSelectedPlace);

        return Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            primary: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 40,
              ),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: mapPanel),
                        const SizedBox(width: 16),
                        SizedBox(width: 390, child: sidePanel),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        mapPanel,
                        const SizedBox(height: 16),
                        sidePanel,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  /// 지도 터치 결과를 초기값으로 사용해 장소 등록 모달을 엽니다.
  Future<void> _openNewPlaceDialog(MapTouchResult result) async {
    final state = context.read<AppState>();
    final canContinue = await _handleExistingPendingPlace(state);
    if (!canContinue || !mounted) {
      return;
    }

    final place = PlaceMarker(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      mapId: state.selectedMap.id,
      name: '새 장소',
      category: 'information',
      x: result.mapX,
      y: result.mapY,
      z: 0.0,
      yawDeg: 0.0,
      pixelX: result.pixelX,
      pixelY: result.pixelY,
      memo: '',
      updatedAt: DateTime.now(),
    );
    final saved = await showDialog<PlaceMarker>(
      context: context,
      builder: (_) => PlaceEditDialog(initialPlace: place),
    );
    if (saved != null && mounted) {
      state.setPendingPlace(saved.copyWith(mapId: state.selectedMap.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('장소를 임시 저장했습니다. ROS 저장 버튼을 눌러 확정하세요.')),
      );
    }
  }

  Future<bool> _handleExistingPendingPlace(AppState state) async {
    final pending = state.pendingPlace;
    if (pending == null) {
      return true;
    }

    final action = await showDialog<_PendingPlaceAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('임시 저장된 장소가 있습니다'),
        content: Text(
          '${pending.name} 장소가 아직 ROS2에 저장되지 않았습니다.\n'
          '이 장소를 먼저 저장할까요, 삭제하고 새 장소를 등록할까요?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_PendingPlaceAction.cancel),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_PendingPlaceAction.discard),
            child: const Text('삭제하고 새 등록'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(_PendingPlaceAction.publish),
            child: const Text('이전 장소 저장'),
          ),
        ],
      ),
    );

    if (!mounted || action == null || action == _PendingPlaceAction.cancel) {
      return false;
    }
    if (action == _PendingPlaceAction.discard) {
      state.discardPendingPlace();
      return true;
    }

    state.selectPlace(pending);
    final ok = await state.publishSelectedLocation();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '이전 임시 장소를 ROS2에 저장했습니다' : '이전 장소 저장에 실패했습니다'),
        ),
      );
    }
    return ok;
  }

  Future<void> _editSelectedPlace() async {
    final state = context.read<AppState>();
    final place = state.selectedPlace;
    if (place == null) {
      return;
    }
    final saved = await showDialog<PlaceMarker>(
      context: context,
      builder: (_) => PlaceEditDialog(
        initialPlace: place,
        saveLabel: state.pendingPlace?.id == place.id ? '장소 임시 저장' : '수정 저장',
      ),
    );
    if (saved != null && mounted) {
      state.updatePlace(saved.copyWith(mapId: state.selectedMap.id));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('장소 정보를 수정했습니다')));
    }
  }
}

enum _PendingPlaceAction { cancel, publish, discard }

List<PlaceMarker> _placesForMap(List<PlaceMarker> places, String mapId) {
  return places
      .where((place) => place.mapId.isEmpty || place.mapId == mapId)
      .toList();
}

class _MapPanel extends StatelessWidget {
  const _MapPanel({
    required this.refreshSeed,
    required this.onRefresh,
    required this.onTapResult,
  });

  final int refreshSeed;
  final VoidCallback onRefresh;
  final ValueChanged<MapTouchResult> onTapResult;

  @override
  Widget build(BuildContext context) {
    final maps = context.select<AppState, List<BuildingMap>>(
      (state) => state.maps,
    );
    final selectedMap = context.select<AppState, BuildingMap>(
      (state) => state.selectedMap,
    );
    final settings = context.select<AppState, AppSettings>(
      (state) => state.settings,
    );
    final places = context.select<AppState, List<PlaceMarker>>(
      (state) => state.places,
    );
    final pendingPlace = context.select<AppState, PlaceMarker?>(
      (state) => state.pendingPlace,
    );
    final selectedPlace = context.select<AppState, PlaceMarker?>(
      (state) => state.selectedPlace,
    );
    final placesForMap = _placesForMap(places, selectedMap.id);
    final visiblePlaces =
        pendingPlace == null || pendingPlace.mapId != selectedMap.id
        ? placesForMap
        : [...placesForMap, pendingPlace];
    final mapSettings = settings.copyWith(
      mapUrl: selectedMap.mapUrl,
      mapId: selectedMap.id,
      mapResolution: selectedMap.resolution,
      mapOriginX: selectedMap.originX,
      mapOriginY: selectedMap.originY,
      originalMapWidth: selectedMap.width,
      originalMapHeight: selectedMap.height,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '장소 저장',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: DropdownButtonFormField<BuildingMap>(
                  initialValue: selectedMap,
                  decoration: const InputDecoration(labelText: '불러올 지도'),
                  items: maps
                      .map(
                        (map) => DropdownMenuItem(
                          value: map,
                          child: Text(
                            map.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (map) {
                    if (map != null) {
                      context.read<AppState>().selectMap(map);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () {
                context.read<AppState>().requestMapList();
                context.read<AppState>().requestLocationList();
                onRefresh();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('새로고침'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        MapViewer(
          settings: mapSettings,
          places: visiblePlaces,
          selectedPlace: selectedPlace,
          refreshSeed: refreshSeed,
          markerStyle: MapMarkerStyle.dot,
          onMapTap: onTapResult,
          onMarkerTap: context.read<AppState>().selectPlace,
          onMapLoadStateChanged: context.read<AppState>().setMapServerReady,
          onOutsideTap: () => ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('지도 영역을 선택하세요'))),
        ),
      ],
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final place = context.select<AppState, PlaceMarker?>(
      (state) => state.selectedPlace,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SavedPlacesDropdown(),
        _PlaceInfoCard(place: place, onEdit: onEdit),
      ],
    );
  }
}

class _SavedPlacesDropdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final allPlaces = context.select<AppState, List<PlaceMarker>>(
      (state) => state.places,
    );
    final selectedMapId = context.select<AppState, String>(
      (state) => state.selectedMap.id,
    );
    final selected = context.select<AppState, PlaceMarker?>(
      (state) => state.selectedPlace,
    );
    final places = _placesForMap(allPlaces, selectedMapId);
    final selectedPlace =
        selected != null && places.any((place) => place.id == selected.id)
        ? selected
        : null;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '저장된 장소',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Chip(
                  label: Text('${places.length}개'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PlaceMarker>(
              initialValue: selectedPlace,
              decoration: const InputDecoration(labelText: '장소 선택'),
              items: places
                  .map(
                    (place) =>
                        DropdownMenuItem(value: place, child: Text(place.name)),
                  )
                  .toList(),
              onChanged: places.isEmpty
                  ? null
                  : (place) {
                      if (place != null) {
                        context.read<AppState>().selectPlace(place);
                      }
                    },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: selectedPlace == null
                  ? null
                  : () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('선택 장소 삭제'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final state = context.read<AppState>();
    final place = state.selectedPlace;
    if (place == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('장소 삭제'),
        content: Text('${place.name} 장소를 ROS2 저장소에서도 삭제합니다. 계속할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final ok = await state.deleteSelectedPlace();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok ? 'ROS2에 장소 삭제를 요청했습니다' : '장소 삭제 요청에 실패했습니다'),
          ),
        );
      }
    }
  }
}

class _PlaceInfoCard extends StatelessWidget {
  const _PlaceInfoCard({required this.place, required this.onEdit});

  final PlaceMarker? place;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final pendingPlaceId = context.select<AppState, String?>(
      (state) => state.pendingPlace?.id,
    );
    final isPending = place != null && pendingPlaceId == place!.id;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '장소 정보 패널',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: place == null ? null : onEdit,
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('수정'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (place == null)
              const Text('선택된 장소가 없습니다.')
            else ...[
              if (isPending) ...[
                const Chip(
                  label: Text('임시 저장'),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(height: 8),
              ],
              _InfoRow(label: '장소명', value: place!.name),
              _InfoRow(label: '카테고리', value: place!.categoryLabel),
              _InfoRow(
                label: 'X / Y / Z',
                value:
                    '${place!.x.toStringAsFixed(2)} / ${place!.y.toStringAsFixed(2)} / ${place!.z.toStringAsFixed(2)} m',
              ),
              _InfoRow(
                label: 'Yaw',
                value: '${place!.yawDeg.toStringAsFixed(1)}°',
              ),
              _InfoRow(
                label: '픽셀',
                value:
                    '${place!.pixelX.toStringAsFixed(1)}, ${place!.pixelY.toStringAsFixed(1)}',
              ),
              _InfoRow(
                label: '메모',
                value: place!.memo.isEmpty ? '없음' : place!.memo,
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: place == null
                    ? null
                    : () async {
                        final ok = await context
                            .read<AppState>()
                            .publishSelectedLocation();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok ? 'ROS2에 장소를 저장했습니다' : 'ROS 저장 실패',
                              ),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.save_rounded),
                label: const Text('ROS2에 장소 저장'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
