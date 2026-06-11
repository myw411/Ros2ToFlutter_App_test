// 이 파일의 역할: 지도 이미지 표시, 장소 등록/수정/삭제, JSON 전송 UI를 제공합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/place_marker.dart';
import '../services/coordinate_transformer.dart';
import '../state/app_state.dart';
import '../widgets/json_preview_card.dart';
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
    return Padding(
      padding: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 980;
          final mapPanel = _MapPanel(
            refreshSeed: _refreshSeed,
            onRefresh: () => setState(() => _refreshSeed++),
            onTapResult: _openNewPlaceDialog,
          );
          final infoPanel = _PlaceInfoPanel(onEdit: _editSelectedPlace);

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: mapPanel),
                const SizedBox(width: 16),
                SizedBox(width: 390, child: infoPanel),
              ],
            );
          }

          return ListView(
            children: [
              mapPanel,
              const SizedBox(height: 16),
              infoPanel,
            ],
          );
        },
      ),
    );
  }

  /// 지도 터치 결과를 초기값으로 사용해 장소 등록 모달을 엽니다.
  Future<void> _openNewPlaceDialog(MapTouchResult result) async {
    final place = PlaceMarker(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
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
      context.read<AppState>().addPlace(saved);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('장소를 저장했습니다')));
    }
  }

  Future<void> _editSelectedPlace() async {
    final state = context.read<AppState>();
    final place = state.selectedPlace;
    if (place == null) {
      return;
    }
    final saved = await showDialog<PlaceMarker>(
      context: context,
      builder: (_) => PlaceEditDialog(initialPlace: place),
    );
    if (saved != null && mounted) {
      state.updatePlace(saved);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('장소를 수정했습니다')));
    }
  }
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
    final state = context.watch<AppState>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('지도 관리', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
            ),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('지도 새로고침'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('지도 이미지 위를 터치하면 장소를 등록할 수 있습니다'))),
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text('핀 추가 안내'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        MapViewer(
          settings: state.settings,
          places: state.places,
          selectedPlace: state.selectedPlace,
          refreshSeed: refreshSeed,
          onMapTap: onTapResult,
          onMarkerTap: state.selectPlace,
          onMapLoadStateChanged: state.setMapServerReady,
          onOutsideTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('지도 영역을 선택하세요'))),
        ),
      ],
    );
  }
}

class _PlaceInfoPanel extends StatelessWidget {
  const _PlaceInfoPanel({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final place = state.selectedPlace;
    return ListView(
      shrinkWrap: true,
      children: [
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('장소 정보 패널', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900))),
                    OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_rounded), label: const Text('위치 수정')),
                  ],
                ),
                const SizedBox(height: 12),
                if (place == null)
                  const Text('선택된 장소가 없습니다.')
                else ...[
                  _InfoRow(label: '장소명', value: place.name),
                  _InfoRow(label: '카테고리', value: place.categoryLabel),
                  _InfoRow(label: 'X / Y / Z', value: '${place.x.toStringAsFixed(2)} / ${place.y.toStringAsFixed(2)} / ${place.z.toStringAsFixed(2)} m'),
                  _InfoRow(label: 'Yaw', value: '${place.yawDeg.toStringAsFixed(1)}°'),
                  _InfoRow(label: '픽셀', value: '${place.pixelX.toStringAsFixed(1)}, ${place.pixelY.toStringAsFixed(1)}'),
                  _InfoRow(label: '메모', value: place.memo.isEmpty ? '없음' : place.memo),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: place == null ? null : onEdit,
                        icon: const Icon(Icons.save_rounded),
                        label: const Text('장소 저장'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: '삭제',
                      onPressed: place == null ? null : state.deleteSelectedPlace,
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        JsonPreviewCard(jsonText: state.selectedLocationJson, onSend: state.publishSelectedLocation),
      ],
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
          SizedBox(width: 82, child: Text(label, style: const TextStyle(color: Color(0xFF64748B)))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
