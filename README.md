# VICA Supervisor

ROS2 Humble `rosbridge_server`와 연결되는 Flutter Android 관리자 앱입니다. 이 앱은 시뮬레이터 전제 앱이 아니라 실제 물리 로봇 운영을 위한 관리자 UI이며, Flutter에서 직접 `/cmd_vel`을 발행하지 않습니다. 모든 주행성 요청은 안전 감독 노드가 처리할 요청 토픽으로만 전송합니다.

## 실행 개요

- 앱 이름: `VICA Supervisor`
- 기본 지도 URL: `http://10.0.2.2:8080/auto_map.png?v=1`
- 기본 rosbridge URL: `ws://10.0.2.2:9090`
- 장소 저장 토픽: `/save_location`
- 메시지 타입: `std_msgs/String`

Android Emulator에서 `10.0.2.2`는 에뮬레이터를 실행 중인 개발 PC의 localhost입니다. ROS2, `rosbridge_server`, 지도 HTTP 서버가 Jetson Orin NX 또는 실제 로봇 네트워크에서 실행 중이면 앱의 설정 화면에서 Jetson의 실제 LAN IP로 바꾸세요.

예:

```text
http://192.168.0.50:8080/auto_map.png?v=1
ws://192.168.0.50:9090
```

## Flutter 실행

```bash
flutter pub get
flutter run
```

Android 네트워크 접근을 위해 `android/app/src/main/AndroidManifest.xml`에 `INTERNET` 권한과 `android:usesCleartextTraffic="true"`가 반영되어 있습니다.

Android Gradle 빌드는 Java 17이 필요합니다. 이 프로젝트는 `android/gradle.properties`에서 `org.gradle.java.home=/usr/lib/jvm/java-17-openjdk-amd64`로 지정해 Flutter/Android 빌드에만 Java 17을 사용합니다. 시스템 기본 Java 11은 바꾸지 않아도 됩니다.

Java 17이 아직 없다면 한 번만 설치하세요.

```bash
sudo apt install openjdk-17-jdk
```

## 지도 이미지 제공

Flutter는 ROS2 파일 시스템의 `my_map.pgm`을 직접 읽지 않습니다. ROS2에서 생성한 지도를 PNG로 변환한 뒤 HTTP 서버로 제공합니다.

```bash
convert ~/map_img/my_map.pgm ~/map_img/auto_map.png
cd ~/map_img
python3 -m http.server 8080
```

앱은 `Image.network`로 `auto_map.png`를 불러오며, 지도 위 터치 좌표를 ROS map 좌표계의 meter 단위 좌표로 변환합니다. `BoxFit.contain`으로 생긴 여백은 터치 영역에서 제외합니다.

## ROS2 연동

rosbridge 실행 예:

```bash
source /opt/ros/humble/setup.bash
ros2 launch rosbridge_server rosbridge_websocket_launch.xml
```

전송 확인:

```bash
ros2 topic echo /save_location
```

Flutter는 `/save_location`에 rosbridge publish 형식으로 `std_msgs/String` JSON을 발행합니다. `/home/myw/ros2_ws/location_data` 같은 저장 경로는 ROS2 `save_location_node` 쪽 설정입니다. Flutter 코드에는 저장 경로를 하드코딩하지 않고 JSON만 전송합니다.

앱 시작 후 저장된 장소는 ROS2 저장 노드에서 다시 불러옵니다. `save_location_node`는 다음 토픽도 사용합니다.

| 토픽 | 방향 | 타입 | 역할 |
| --- | --- | --- | --- |
| `/location_list_request` | Flutter → ROS2 | `std_msgs/String` | `location_data`에 저장된 장소 목록 요청 |
| `/location_list` | ROS2 → Flutter | `std_msgs/String` | 저장된 장소 JSON 목록 발행 |
| `/delete_location_request` | Flutter → ROS2 | `std_msgs/String` | 특정 장소 JSON 파일 삭제 요청 |
| `/location_storage_event` | ROS2 → Flutter | `std_msgs/String` | 저장/삭제 결과 이벤트 알림 |
| `/map_list_request` | Flutter → ROS2 | `std_msgs/String` | ROS2에 저장된 지도 목록 요청 |
| `/map_list` | ROS2 → Flutter | `std_msgs/String` | 지도 ID, 이름, URL, 좌표 보정값 목록 발행 |

앱 설정 화면에서 바꾼 지도 URL, rosbridge URL, `map_id`, 관리자 이름은 기기에 저장되어 다음 실행에도 유지됩니다.

여러 층 지도는 기본적으로 `~/map_img` 폴더의 PNG 파일을 스캔합니다. 다른 폴더나 HTTP 기준 주소를 쓰려면 ROS2 저장 노드 실행 전에 환경변수를 지정하세요.

```bash
export VICA_MAP_DIR=$HOME/map_img
export VICA_MAP_HTTP_BASE_URL=http://10.0.2.2:8080
ros2 run my_flutter_pkg save_location_node
```

## 안전 구조

- 앱은 `/cmd_vel`을 직접 발행하지 않습니다.
- 원격 제어 버튼은 `/remote_control_request`로 요청 JSON만 보냅니다.
- 긴급 정지는 `/emergency_stop_request`로 분리되어 있으며 확인 다이얼로그를 거칩니다.
- 실제 로봇 제어는 별도 `safety_node`가 승인하고 최종 속도 명령을 발행해야 합니다.

토픽 이름은 `lib/config/ros_topics.dart`에서 한 번에 수정할 수 있습니다. 네트워크 기본값은 `lib/config/default_config.dart`와 앱 설정 화면에서 관리합니다.
