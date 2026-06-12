// 이 파일의 역할: ROS2에 저장된 지도별 장소를 조회 전용으로 보여줍니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/building_map.dart';
import '../models/place_marker.dart';
import '../state/app_state.dart';
import '../widgets/map_viewer.dart';

class MapPlaceOverviewScreen extends StatefulWidget {
  const MapPlaceOverviewScreen({super.key});

  @override
  State<MapPlaceOverviewScreen> createState() => _MapPlaceOverviewScreenState();
}

class _MapPlaceOverviewScreenState extends State<MapPlaceOverviewScreen> {
  int _refreshSeed = 1;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final places = state.placesForSelectedMap;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text(
            '지도별 장소 보기',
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
                    initialValue: state.selectedMap,
                    decoration: const InputDecoration(labelText: '지도 선택'),
                    items: state.maps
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
                  setState(() => _refreshSeed++);
                },
                icon: const Icon(Icons.sync_rounded),
                label: const Text('동기화'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MapViewer(
            settings: state.selectedMapSettings,
            places: places,
            selectedPlace: state.selectedPlace,
            refreshSeed: _refreshSeed,
            markerStyle: MapMarkerStyle.compactPin,
            allowMapTap: false,
            onMapTap: (_) {},
            onMarkerTap: state.selectPlace,
            onMapLoadStateChanged: state.setMapServerReady,
            onOutsideTap: () {},
          ),
          const SizedBox(height: 16),
          Card(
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
                          '저장된 장소 목록',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                      Chip(label: Text('${places.length}개')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (places.isEmpty)
                    const Text('선택한 지도에 저장된 장소가 없습니다.')
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final place in places)
                          _PlaceChoice(
                            place: place,
                            selected: state.selectedPlace?.id == place.id,
                            onTap: () =>
                                context.read<AppState>().selectPlace(place),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceChoice extends StatelessWidget {
  const _PlaceChoice({
    required this.place,
    required this.selected,
    required this.onTap,
  });

  final PlaceMarker place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        Icons.place_rounded,
        size: 18,
        color: selected ? Colors.white : const Color(0xFF1E3A8A),
      ),
      selected: selected,
      label: Text(place.name),
      onSelected: (_) => onTap(),
    );
  }
}
