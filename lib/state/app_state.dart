// 이 파일의 역할: 앱 전체 상태, 장소/로봇/설정 변경, ROS 전송과 로그 추가를 관리합니다.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../config/ros_topics.dart';
import '../data/initial_data.dart';
import '../models/app_log.dart';
import '../models/app_settings.dart';
import '../models/place_marker.dart';
import '../models/robot.dart';
import '../models/robot_status.dart';
import '../services/json_location_builder.dart';
import '../services/rosbridge_service.dart';

class AppState extends ChangeNotifier {
  AppState() {
    settings = InitialData.settings();
    robots = InitialData.robots();
    places = InitialData.places();
    logs = InitialData.logs();
    selectedPlace = places.first;
  }

  late AppSettings settings;
  late List<Robot> robots;
  late List<PlaceMarker> places;
  late List<AppLog> logs;
  PlaceMarker? selectedPlace;
  AppLogType? activeLogFilter;
  bool rosConnected = false;
  bool mapServerReady = false;

  final RosbridgeService _rosbridge = RosbridgeService();

  int get totalRobots => robots.length;
  int get movingRobots => robots.where((robot) => robot.status == RobotStatus.moving || robot.status == RobotStatus.guiding).length;
  int get standbyRobots => robots.where((robot) => robot.status == RobotStatus.standby).length;
  int get errorRobots => robots.where((robot) => robot.status == RobotStatus.error || robot.status == RobotStatus.emergencyStopped).length;
  Robot get selectedRobot => robots.first;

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
      settings: settings,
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

  void addPlace(PlaceMarker place) {
    places = [...places, place];
    selectedPlace = place;
    addLog(AppLogType.locationSaved, '좌표 등록', '${place.name} 좌표를 등록했습니다.');
  }

  void updatePlace(PlaceMarker place) {
    places = places.map((item) => item.id == place.id ? place : item).toList();
    selectedPlace = place;
    addLog(AppLogType.locationUpdated, '좌표 수정', '${place.name} 좌표를 수정했습니다.');
  }

  void deleteSelectedPlace() {
    final place = selectedPlace;
    if (place == null) {
      return;
    }
    places = places.where((item) => item.id != place.id).toList();
    selectedPlace = places.isEmpty ? null : places.first;
    addLog(AppLogType.locationDeleted, '좌표 삭제', '${place.name} 좌표를 삭제했습니다.');
  }

  void updateRobotStatus(String robotId, RobotStatus status) {
    robots = robots
        .map((robot) => robot.id == robotId ? robot.copyWith(status: status, lastSeen: DateTime.now()) : robot)
        .toList();
    addLog(AppLogType.statusChanged, '상태 변경', '$robotId 상태가 ${status.label}(으)로 변경되었습니다.');
  }

  void updateSettings(AppSettings nextSettings) {
    settings = nextSettings;
    addLog(AppLogType.app, '설정 저장', '네트워크 및 지도 설정을 저장했습니다.');
  }

  void setLogFilter(AppLogType? type) {
    activeLogFilter = type;
    notifyListeners();
  }

  void clearLogs() {
    logs = [];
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
      settings: settings,
      robotId: selectedRobot.id,
    );

    try {
      await _ensureRosConnection();
      await _rosbridge.publishString(topic: RosTopics.saveLocation, data: payload);
      addLog(AppLogType.rosSuccess, 'ROS 전송 성공', '${place.name} 좌표를 ${RosTopics.saveLocation} 토픽으로 전송했습니다.');
      return true;
    } catch (_) {
      rosConnected = false;
      addLog(AppLogType.rosFailure, 'ROS 전송 실패', '서버 연결을 확인하세요.');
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
      await _rosbridge.publishString(topic: RosTopics.remoteControlRequest, data: payload);
      addLog(AppLogType.app, '원격 제어 요청', '$command 요청을 안전 토픽으로 전송했습니다.');
      return true;
    } catch (_) {
      rosConnected = false;
      addLog(AppLogType.rosFailure, 'ROS 전송 실패', '원격 제어 요청 전송에 실패했습니다.');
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
      await _rosbridge.publishString(topic: RosTopics.emergencyStopRequest, data: payload);
    } catch (_) {
      rosConnected = false;
      addLog(AppLogType.rosFailure, 'ROS 전송 실패', '긴급 정지 요청 전송에 실패했습니다.');
    }

    updateRobotStatus(robotId, RobotStatus.emergencyStopped);
    addLog(AppLogType.emergencyStop, '긴급 정지', '$robotId 긴급 정지를 실행했습니다.');
    return true;
  }

  /// 연결이 끊겼을 때 한 번 재연결하고, 상태 토픽 구독도 준비합니다.
  Future<void> _ensureRosConnection() async {
    if (!_rosbridge.isConnected) {
      await _rosbridge.connect(settings.rosbridgeUrl, onMessage: _handleRosMessage);
      await _rosbridge.subscribe(topic: RosTopics.robotStatus, type: 'std_msgs/String');
      await _rosbridge.subscribe(topic: RosTopics.emergencyStopState, type: 'std_msgs/String');
    }
    rosConnected = _rosbridge.isConnected;
    notifyListeners();
  }

  void _handleRosMessage(String message) {
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      if (decoded['topic'] == RosTopics.robotStatus && decoded['msg'] is Map) {
        addLog(AppLogType.app, '로봇 상태 수신', decoded['msg'].toString());
      }
    } catch (_) {
      addLog(AppLogType.rosFailure, 'ROS 메시지 파싱 실패', '수신한 메시지를 해석하지 못했습니다.');
    }
  }

  void addLog(AppLogType type, String title, String message, {bool notify = true}) {
    logs = [
      AppLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: type,
        title: title,
        message: message,
        createdAt: DateTime.now(),
      ),
      ...logs,
    ];
    if (notify) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    unawaited(_rosbridge.dispose());
    super.dispose();
  }
}
