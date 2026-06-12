// 이 파일의 역할: Flutter와 ROS2가 사용하는 토픽 이름을 한 곳에서 관리합니다.

class RosTopics {
  static const saveLocation = '/save_location';
  static const emergencyStopRequest = '/emergency_stop_request';
  static const emergencyStopState = '/emergency_stop_state';
  static const robotStatus = '/robot_status';
  static const remoteControlRequest = '/remote_control_request';
  static const locationListRequest = '/location_list_request';
  static const locationList = '/location_list';
  static const deleteLocationRequest = '/delete_location_request';
  static const locationStorageEvent = '/location_storage_event';
  static const mapListRequest = '/map_list_request';
  static const mapList = '/map_list';

  // 실제 모터 제어는 safety_node를 거쳐야 하며, 앱은 /cmd_vel을 직접 발행하지 않습니다.
  static const cmdVelRequested = '/cmd_vel_requested';
}
