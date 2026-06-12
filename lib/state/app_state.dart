// 이 파일의 역할: 앱 전체 상태, 장소/로봇/설정 변경, ROS 전송과 로그 추가를 관리합니다.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../config/ros_topics.dart';
import '../data/initial_data.dart';
import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/building_map.dart';
import '../models/place_marker.dart';
import '../models/robot.dart';
import '../models/robot_status.dart';
import '../services/json_location_builder.dart';
import '../services/rosbridge_service.dart';
import '../services/settings_storage_service.dart';

const _maxLogCount = 400;

class AppState extends ChangeNotifier {
  AppState() {
    settings = InitialData.settings();
    robots = InitialData.robots();
    maps = [BuildingMap.defaults()];
    selectedMap = maps.first;
    places = [];
    logs = InitialData.logs();
    unawaited(_loadPersistedSettingsAndSync());
  }

  late AppSettings settings;
  late List<Robot> robots;
  late List<BuildingMap> maps;
  late List<PlaceMarker> places;
  late BuildingMap selectedMap;
  late List<AppLog> logs;
  PlaceMarker? selectedPlace;
  PlaceMarker? pendingPlace;
  AppLogType? activeLogFilter;
  bool rosConnected = false;
  bool mapServerReady = false;

  final RosbridgeService _rosbridge = RosbridgeService();
  final SettingsStorageService _settingsStorage = SettingsStorageService();

  Iterable<Robot> get liveRobots =>
      robots.where((robot) => !robot.isPlaceholder);
  int get totalRobots => liveRobots.length;
  int get movingRobots => liveRobots
      .where(
        (robot) =>
            robot.status == RobotStatus.moving ||
            robot.status == RobotStatus.guiding,
      )
      .length;
  int get standbyRobots =>
      liveRobots.where((robot) => robot.status == RobotStatus.standby).length;
  int get errorRobots => liveRobots
      .where(
        (robot) =>
            robot.status == RobotStatus.error ||
            robot.status == RobotStatus.emergencyStopped,
      )
      .length;
  Robot get selectedRobot => robots.first;
  bool get hasLiveRobotStatus => robots.any((robot) => !robot.isPlaceholder);
  AppSettings get selectedMapSettings => settings.copyWith(
    mapUrl: selectedMap.mapUrl,
    mapId: selectedMap.id,
    mapResolution: selectedMap.resolution,
    mapOriginX: selectedMap.originX,
    mapOriginY: selectedMap.originY,
    originalMapWidth: selectedMap.width,
    originalMapHeight: selectedMap.height,
  );

  List<PlaceMarker> get placesForSelectedMap {
    return places
        .where((place) => place.mapId.isEmpty || place.mapId == selectedMap.id)
        .toList();
  }

  List<PlaceMarker> get visiblePlacesForSelectedMap {
    final pending = pendingPlace;
    if (pending == null || pending.mapId != selectedMap.id) {
      return placesForSelectedMap;
    }
    return [...placesForSelectedMap, pending];
  }

  List<AppLog> get visibleLogs {
    final filter = activeLogFilter;
    if (filter == null) {
      return logs;
    }
    return logs.where((log) => log.type == filter).toList();
  }

  String get selectedLocationJson {
    final place = selectedPlace;
    if (place == null) {
      return '{\n  "message": "선택된 장소가 없습니다."\n}';
    }
    return JsonLocationBuilder.build(
      place: place,
      settings: _settingsForPlace(place),
      robotId: selectedRobot.id,
    );
  }

  /// 지도 이미지 로딩 상태를 대시보드 카드와 로그에 반영합니다.
  void setMapServerReady(bool ready) {
    if (mapServerReady == ready) {
      return;
    }
    mapServerReady = ready;
    addLog(
      AppLogType.app,
      ready ? '지도 서버 연결' : '지도 서버 확인 필요',
      ready ? '지도 이미지를 정상적으로 불러왔습니다.' : '지도 이미지를 불러오지 못했습니다.',
      notify: false,
    );
    notifyListeners();
  }

  void selectPlace(PlaceMarker place) {
    selectedPlace = place;
    notifyListeners();
  }

  void selectMap(BuildingMap map) {
    selectedMap = map;
    settings = settings.copyWith(mapUrl: map.mapUrl, mapId: map.id);
    selectedPlace = placesForSelectedMap.isEmpty
        ? null
        : placesForSelectedMap.first;
    notifyListeners();
  }

  void addPlace(PlaceMarker place) {
    places = [...places, place];
    selectedPlace = place;
    addLog(AppLogType.locationSaved, '좌표 등록', '${place.name} 좌표를 등록했습니다.');
  }

  void setPendingPlace(PlaceMarker place) {
    pendingPlace = place;
    selectedPlace = place;
    addLog(
      AppLogType.locationSaved,
      '장소 임시 저장',
      '${place.name} 좌표를 앱에 임시 저장했습니다.',
    );
  }

  void discardPendingPlace() {
    final pending = pendingPlace;
    if (pending == null) {
      return;
    }
    pendingPlace = null;
    if (selectedPlace?.id == pending.id) {
      selectedPlace = placesForSelectedMap.isEmpty
          ? null
          : placesForSelectedMap.first;
    }
    addLog(
      AppLogType.locationDeleted,
      '임시 장소 삭제',
      '${pending.name} 임시 저장을 삭제했습니다.',
    );
  }

  void updatePlace(PlaceMarker place) {
    if (pendingPlace?.id == place.id) {
      pendingPlace = place;
      selectedPlace = place;
      addLog(
        AppLogType.locationUpdated,
        '임시 장소 수정',
        '${place.name} 좌표를 수정했습니다.',
      );
      return;
    }

    places = places.map((item) => item.id == place.id ? place : item).toList();
    selectedPlace = place;
    addLog(AppLogType.locationUpdated, '좌표 수정', '${place.name} 좌표를 수정했습니다.');
  }

  Future<bool> deleteSelectedPlace() async {
    final place = selectedPlace;
    if (place == null) {
      return false;
    }

    final payload = jsonEncode({
      'location_name': place.name,
      'id': place.id,
      'requested_by': settings.adminName,
      'timestamp': DateTime.now().toIso8601String(),
    });

    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.deleteLocationRequest,
        data: payload,
      );
      addLog(
        AppLogType.locationDeleted,
        '좌표 삭제 요청',
        '${place.name} 삭제를 ROS2에 요청했습니다.',
      );
      await requestLocationList();
      return true;
    } catch (error) {
      rosConnected = false;
      addLog(
        AppLogType.rosFailure,
        'ROS 삭제 실패',
        '서버 연결 또는 삭제 노드를 확인하세요. ($error)',
      );
      return false;
    }
  }

  void updateRobotStatus(String robotId, RobotStatus status) {
    robots = robots
        .map(
          (robot) => robot.id == robotId
              ? robot.copyWith(status: status, lastSeen: DateTime.now())
              : robot,
        )
        .toList();
    addLog(
      AppLogType.statusChanged,
      '상태 변경',
      '$robotId 상태가 ${status.label}(으)로 변경되었습니다.',
    );
  }

  void updateSettings(AppSettings nextSettings) {
    settings = nextSettings;
    unawaited(_settingsStorage.save(nextSettings));
    addLog(AppLogType.app, '설정 저장', '네트워크 및 지도 설정을 저장했습니다.');
    unawaited(requestMapList());
    unawaited(requestLocationList());
  }

  void setLogFilter(AppLogType? type) {
    activeLogFilter = type;
    notifyListeners();
  }

  void clearLogs() {
    logs = [];
    notifyListeners();
  }

  void clearVisibleLogs() {
    final filter = activeLogFilter;
    if (filter == null) {
      logs = [];
    } else {
      logs = logs.where((log) => log.type != filter).toList();
    }
    notifyListeners();
  }

  /// /save_location으로 std_msgs/String JSON을 전송합니다.
  Future<bool> publishSelectedLocation() async {
    final place = selectedPlace;
    if (place == null) {
      addLog(AppLogType.rosFailure, 'ROS 전송 실패', '선택된 장소가 없습니다.');
      return false;
    }

    final payload = JsonLocationBuilder.build(
      place: place,
      settings: _settingsForPlace(place),
      robotId: selectedRobot.id,
    );

    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.saveLocation,
        data: payload,
      );
      addLog(
        AppLogType.rosSuccess,
        'ROS 전송 성공',
        '${place.name} 좌표를 ${RosTopics.saveLocation} 토픽으로 전송했습니다.',
      );
      if (pendingPlace?.id == place.id) {
        pendingPlace = null;
      }
      await requestLocationList();
      return true;
    } catch (error) {
      rosConnected = false;
      addLog(AppLogType.rosFailure, 'ROS 전송 실패', '서버 연결을 확인하세요. ($error)');
      return false;
    }
  }

  /// 원격 제어는 안전 요청 토픽으로만 보내며 /cmd_vel을 직접 발행하지 않습니다.
  Future<bool> sendRemoteControlRequest({
    required String robotId,
    required String command,
    required double speedLimit,
    required bool slowMode,
  }) async {
    final payload = jsonEncode({
      'robot_id': robotId,
      'command': command,
      'speed_limit_mps': double.parse(speedLimit.toStringAsFixed(2)),
      'slow_mode': slowMode,
      'requested_by': settings.adminName,
      'timestamp': DateTime.now().toIso8601String(),
      'note': '실제 로봇 제어는 safety_node에서 승인해야 합니다.',
    });

    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.remoteControlRequest,
        data: payload,
      );
      addLog(AppLogType.app, '원격 제어 요청', '$command 요청을 안전 토픽으로 전송했습니다.');
      return true;
    } catch (error) {
      rosConnected = false;
      addLog(
        AppLogType.rosFailure,
        'ROS 전송 실패',
        '원격 제어 요청 전송에 실패했습니다. ($error)',
      );
      return false;
    }
  }

  Future<bool> requestEmergencyStop(String robotId) async {
    final payload = jsonEncode({
      'robot_id': robotId,
      'requested_by': settings.adminName,
      'reason': '관리자 앱 긴급 정지 요청',
      'timestamp': DateTime.now().toIso8601String(),
    });

    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.emergencyStopRequest,
        data: payload,
      );
    } catch (error) {
      rosConnected = false;
      addLog(
        AppLogType.rosFailure,
        'ROS 전송 실패',
        '긴급 정지 요청 전송에 실패했습니다. ($error)',
      );
    }

    updateRobotStatus(robotId, RobotStatus.emergencyStopped);
    addLog(AppLogType.emergencyStop, '긴급 정지', '$robotId 긴급 정지를 실행했습니다.');
    return true;
  }

  /// ROS2 location_data 폴더의 현재 파일 목록을 요청합니다.
  Future<bool> requestLocationList() async {
    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.locationListRequest,
        data: jsonEncode({
          'requested_by': settings.adminName,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
      addLog(AppLogType.app, '장소 목록 요청', 'ROS2 저장 장소 목록을 요청했습니다.');
      return true;
    } catch (error) {
      rosConnected = false;
      addLog(
        AppLogType.rosFailure,
        '장소 목록 요청 실패',
        'rosbridge 연결을 확인하세요. ($error)',
      );
      return false;
    }
  }

  /// ROS2에 저장된 여러 지도 목록을 요청합니다.
  Future<bool> requestMapList() async {
    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(
        topic: RosTopics.mapListRequest,
        data: jsonEncode({
          'requested_by': settings.adminName,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
      addLog(AppLogType.app, '지도 목록 요청', 'ROS2 저장 지도 목록을 요청했습니다.');
      return true;
    } catch (error) {
      rosConnected = false;
      addLog(
        AppLogType.rosFailure,
        '지도 목록 요청 실패',
        'rosbridge 연결을 확인하세요. ($error)',
      );
      return false;
    }
  }

  /// 연결이 끊겼을 때 한 번 재연결하고, 상태 토픽 구독도 준비합니다.
  Future<void> _ensureRosConnection() async {
    if (!_rosbridge.isConnected) {
      await _rosbridge.connect(
        settings.rosbridgeUrl,
        onMessage: _handleRosMessage,
      );
      await _rosbridge.subscribe(
        topic: RosTopics.robotStatus,
        type: 'std_msgs/String',
      );
      await _rosbridge.subscribe(
        topic: RosTopics.emergencyStopState,
        type: 'std_msgs/String',
      );
      await _rosbridge.subscribe(
        topic: RosTopics.locationList,
        type: 'std_msgs/String',
      );
      await _rosbridge.subscribe(
        topic: RosTopics.locationStorageEvent,
        type: 'std_msgs/String',
      );
      await _rosbridge.subscribe(
        topic: RosTopics.mapList,
        type: 'std_msgs/String',
      );
    }
    final nextConnected = _rosbridge.isConnected;
    if (rosConnected != nextConnected) {
      rosConnected = nextConnected;
      notifyListeners();
    }
  }

  void _handleRosMessage(String message) {
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final topic = decoded['topic'];
      final msg = decoded['msg'];
      if (msg is! Map) {
        return;
      }

      if (topic == RosTopics.robotStatus) {
        _syncRobotStatus(msg);
      } else if (topic == RosTopics.locationList) {
        _syncPlacesFromRosMessage(msg);
      } else if (topic == RosTopics.locationStorageEvent) {
        addLog(
          AppLogType.app,
          '장소 저장소 이벤트',
          msg['data']?.toString() ?? msg.toString(),
        );
      } else if (topic == RosTopics.mapList) {
        _syncMapsFromRosMessage(msg);
      }
    } catch (error) {
      addLog(
        AppLogType.rosFailure,
        'ROS 메시지 파싱 실패',
        '수신한 메시지를 해석하지 못했습니다. ($error)',
      );
    }
  }

  Future<void> _loadPersistedSettingsAndSync() async {
    settings = await _settingsStorage.load(settings);
    addLog(AppLogType.app, '설정 불러오기', '저장된 앱 설정을 적용했습니다.', notify: false);
    notifyListeners();
    unawaited(requestMapList());
    unawaited(requestLocationList());
  }

  void _syncPlacesFromRosMessage(Map<dynamic, dynamic> msg) {
    final rawData = msg['data'];
    final decoded = rawData is String ? jsonDecode(rawData) : rawData;
    final rawPlaces = decoded is Map ? decoded['locations'] : decoded;
    if (rawPlaces is! List) {
      addLog(AppLogType.rosFailure, '장소 목록 파싱 실패', 'ROS2 장소 목록 형식이 올바르지 않습니다.');
      return;
    }

    final nextPlaces = <PlaceMarker>[];
    for (final item in rawPlaces) {
      if (item is! Map) {
        addLog(
          AppLogType.rosFailure,
          '장소 항목 무시',
          'Map 형식이 아닌 장소 항목을 건너뛰었습니다: $item',
          notify: false,
        );
        continue;
      }
      try {
        nextPlaces.add(
          PlaceMarker.fromRosJson(Map<String, dynamic>.from(item)),
        );
      } catch (error) {
        addLog(
          AppLogType.rosFailure,
          '장소 항목 파싱 실패',
          '장소 항목을 읽지 못해 건너뛰었습니다. ($error)',
          notify: false,
        );
      }
    }
    nextPlaces.sort((a, b) => a.name.compareTo(b.name));

    final selectedId = selectedPlace?.id;
    final placesChanged = !_samePlaceList(places, nextPlaces);
    places = nextPlaces;
    final visiblePlaces = placesForSelectedMap;
    final previousSelectedPlace = selectedPlace;
    if (pendingPlace != null && selectedId == pendingPlace!.id) {
      selectedPlace = pendingPlace;
    } else {
      selectedPlace = places.isEmpty
          ? null
          : visiblePlaces.isEmpty
          ? null
          : visiblePlaces.firstWhere(
              (place) => place.id == selectedId,
              orElse: () => visiblePlaces.first,
            );
    }
    final selectedChanged = previousSelectedPlace?.id != selectedPlace?.id;
    addLog(
      AppLogType.app,
      '장소 목록 동기화',
      'ROS2에서 ${places.length}개 장소를 불러왔습니다.',
      notify: false,
    );
    if (placesChanged || selectedChanged) {
      notifyListeners();
    }
  }

  void _syncMapsFromRosMessage(Map<dynamic, dynamic> msg) {
    final rawData = msg['data'];
    final decoded = rawData is String ? jsonDecode(rawData) : rawData;
    final rawMaps = decoded is Map ? decoded['maps'] : decoded;
    if (rawMaps is! List) {
      addLog(AppLogType.rosFailure, '지도 목록 파싱 실패', 'ROS2 지도 목록 형식이 올바르지 않습니다.');
      return;
    }

    final nextMaps = <BuildingMap>[];
    for (final item in rawMaps) {
      if (item is Map) {
        nextMaps.add(BuildingMap.fromRosJson(Map<String, dynamic>.from(item)));
      }
    }

    if (nextMaps.isEmpty) {
      return;
    }

    final previousId = selectedMap.id;
    final mapsChanged = !_sameMapList(maps, nextMaps);
    maps = nextMaps;
    final previousSelectedMap = selectedMap;
    selectedMap = maps.firstWhere(
      (map) => map.id == previousId,
      orElse: () => maps.first,
    );
    settings = settings.copyWith(
      mapUrl: selectedMap.mapUrl,
      mapId: selectedMap.id,
    );
    addLog(
      AppLogType.app,
      '지도 목록 동기화',
      'ROS2에서 ${maps.length}개 지도를 불러왔습니다.',
      notify: false,
    );
    if (mapsChanged || previousSelectedMap.id != selectedMap.id) {
      notifyListeners();
    }
  }

  void _syncRobotStatus(Map<dynamic, dynamic> msg) {
    final rawData = msg['data'];
    final decoded = rawData is String ? jsonDecode(rawData) : rawData;
    if (decoded is! Map) {
      addLog(
        AppLogType.rosFailure,
        '로봇 상태 파싱 실패',
        'robot_status 메시지 형식이 올바르지 않습니다.',
      );
      return;
    }

    final robot = Robot.fromStatusJson(Map<String, dynamic>.from(decoded));
    final existingIndex = robots.indexWhere((item) => item.id == robot.id);
    if (existingIndex >= 0 &&
        _sameRobotDisplayData(robots[existingIndex], robot)) {
      return;
    }

    final liveRobots = robots.where((item) => item.id != robot.id).toList();
    robots = [robot, ...liveRobots.where((item) => !item.isPlaceholder)];
    addLog(
      AppLogType.app,
      '로봇 상태 수신',
      '${robot.name} 상태: ${robot.status.label}',
      notify: false,
    );
    notifyListeners();
  }

  void addLog(
    AppLogType type,
    String title,
    String message, {
    bool notify = true,
  }) {
    final nextLogs = [
      AppLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: type,
        title: title,
        message: message,
        createdAt: DateTime.now(),
      ),
      ...logs,
    ];
    logs = nextLogs.length > _maxLogCount
        ? nextLogs.take(_maxLogCount).toList()
        : nextLogs;
    if (notify) {
      notifyListeners();
    }
  }

  bool _sameRobotDisplayData(Robot a, Robot b) {
    return a.id == b.id &&
        a.name == b.name &&
        a.currentLocation == b.currentLocation &&
        a.currentGoal == b.currentGoal &&
        a.status == b.status &&
        a.isPlaceholder == b.isPlaceholder;
  }

  bool _sameMapList(List<BuildingMap> a, List<BuildingMap> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index++) {
      final left = a[index];
      final right = b[index];
      if (left.id != right.id ||
          left.name != right.name ||
          left.mapUrl != right.mapUrl ||
          left.resolution != right.resolution ||
          left.originX != right.originX ||
          left.originY != right.originY ||
          left.width != right.width ||
          left.height != right.height) {
        return false;
      }
    }
    return true;
  }

  bool _samePlaceList(List<PlaceMarker> a, List<PlaceMarker> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index++) {
      final left = a[index];
      final right = b[index];
      if (left.id != right.id ||
          left.mapId != right.mapId ||
          left.name != right.name ||
          left.category != right.category ||
          left.x != right.x ||
          left.y != right.y ||
          left.z != right.z ||
          left.yawDeg != right.yawDeg ||
          left.pixelX != right.pixelX ||
          left.pixelY != right.pixelY ||
          left.memo != right.memo) {
        return false;
      }
    }
    return true;
  }

  AppSettings _settingsForPlace(PlaceMarker place) {
    final map = maps.firstWhere(
      (item) => item.id == place.mapId,
      orElse: () => selectedMap,
    );
    return settings.copyWith(
      mapUrl: map.mapUrl,
      mapId: map.id,
      mapResolution: map.resolution,
      mapOriginX: map.originX,
      mapOriginY: map.originY,
      originalMapWidth: map.width,
      originalMapHeight: map.height,
    );
  }

  @override
  void dispose() {
    unawaited(_rosbridge.dispose());
    super.dispose();
  }
}
