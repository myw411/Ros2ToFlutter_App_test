// 이 파일의 역할: 앱 설정 화면에서 바꾼 네트워크 주소와 map_id를 다음 실행에도 유지합니다.

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsStorageService {
  static const _mapUrlKey = 'settings.map_url';
  static const _rosbridgeUrlKey = 'settings.rosbridge_url';
  static const _mapIdKey = 'settings.map_id';
  static const _adminNameKey = 'settings.admin_name';

  /// 저장된 값이 있으면 기본 AppSettings 위에 덮어씁니다.
  Future<AppSettings> load(AppSettings defaults) async {
    final prefs = await SharedPreferences.getInstance();
    return defaults.copyWith(
      mapUrl: prefs.getString(_mapUrlKey) ?? defaults.mapUrl,
      rosbridgeUrl: prefs.getString(_rosbridgeUrlKey) ?? defaults.rosbridgeUrl,
      mapId: prefs.getString(_mapIdKey) ?? defaults.mapId,
      adminName: prefs.getString(_adminNameKey) ?? defaults.adminName,
    );
  }

  /// 사용자가 설정 화면에서 저장한 값만 기기에 보관합니다.
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mapUrlKey, settings.mapUrl);
    await prefs.setString(_rosbridgeUrlKey, settings.rosbridgeUrl);
    await prefs.setString(_mapIdKey, settings.mapId);
    await prefs.setString(_adminNameKey, settings.adminName);
  }
}
