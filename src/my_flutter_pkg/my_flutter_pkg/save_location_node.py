import json
import os
import struct

import rclpy
from rclpy.node import Node
from std_msgs.msg import String


# 이 파일의 역할: Flutter 앱에서 /save_location으로 보낸 장소 JSON을 파일로 저장합니다.

class SaveLocationNode(Node):
    def __init__(self):
        super().__init__('save_location_node')

        self.subscription = self.create_subscription(
            String,
            '/save_location',
            self.listener_callback,
            10
        )
        self.list_request_subscription = self.create_subscription(
            String,
            '/location_list_request',
            self.list_request_callback,
            10
        )
        self.delete_subscription = self.create_subscription(
            String,
            '/delete_location_request',
            self.delete_callback,
            10
        )
        self.location_list_publisher = self.create_publisher(
            String,
            '/location_list',
            10
        )
        self.map_list_request_subscription = self.create_subscription(
            String,
            '/map_list_request',
            self.map_list_request_callback,
            10
        )
        self.map_list_publisher = self.create_publisher(
            String,
            '/map_list',
            10
        )
        self.storage_event_publisher = self.create_publisher(
            String,
            '/location_storage_event',
            10
        )
	# 플러터에서 찍은 좌표 JSON파일은 아래 경로에 저장해라
	# save JSON file in this path
	# self.save_dir = "/home/myw/ros2_ws/location_data 와 같은 의미.os.path.expanduser함수를 쓰면 사용자 이름이 바뀌어도 자동으로 찾아감 
        self.save_dir = os.path.expanduser('~/ros2_ws/location_data') 
        self.map_dir = os.path.expanduser(os.environ.get('VICA_MAP_DIR', '~/map_img'))
        self.map_http_base_url = os.environ.get('VICA_MAP_HTTP_BASE_URL', 'http://10.0.2.2:8080')
        os.makedirs(self.save_dir, exist_ok=True)

        self.get_logger().info(f'좌표 저장 대기 중... 저장 경로: {self.save_dir}')
        self.get_logger().info(f'지도 목록 경로: {self.map_dir}, HTTP 기준 주소: {self.map_http_base_url}')

    def listener_callback(self, msg):
        try:
            data = json.loads(msg.data)

            place_name = data.get('location_name') or data.get('name', '')
            place_name = place_name.strip()
            if not place_name:
                self.get_logger().error('장소 이름이 비어 있습니다. location_name 또는 name 필드를 확인하세요.')
                return

            safe_name = place_name.replace('/', '_').replace(' ', '_')
            save_path = os.path.join(self.save_dir, f'{safe_name}.json')
            previous_id = data.get('id', '').strip() if isinstance(data.get('id'), str) else ''
            previous_path = self.path_for_place(previous_id) if previous_id else ''

            with open(save_path, 'w', encoding='utf-8') as f:
                json.dump(data, f, ensure_ascii=False, indent=4)

            if previous_path and previous_path != save_path and os.path.exists(previous_path):
                os.remove(previous_path)
                self.get_logger().info(f'이름 변경으로 이전 장소 파일 삭제: {previous_path}')

            self.get_logger().info(f'장소 저장 완료: {save_path}')
            self.publish_storage_event('saved', place_name, save_path)
            self.publish_location_list()

        except Exception as e:
            self.get_logger().error(f'저장 실패: {e}')
            self.publish_storage_event('save_failed', '', str(e))

    def list_request_callback(self, msg):
        self.get_logger().info('Flutter 앱에서 장소 목록을 요청했습니다.')
        self.publish_location_list()

    def map_list_request_callback(self, msg):
        self.get_logger().info('Flutter 앱에서 지도 목록을 요청했습니다.')
        self.publish_map_list()

    def delete_callback(self, msg):
        try:
            data = json.loads(msg.data)
            place_name = data.get('location_name') or data.get('name') or data.get('id') or ''
            place_name = place_name.strip()
            if not place_name:
                self.get_logger().error('삭제할 장소 이름이 비어 있습니다.')
                self.publish_storage_event('delete_failed', '', '장소 이름이 비어 있습니다.')
                return

            save_path = self.path_for_place(place_name)
            if not os.path.exists(save_path):
                self.get_logger().warn(f'삭제할 장소 파일이 없습니다: {save_path}')
                self.publish_storage_event('delete_missing', place_name, save_path)
                self.publish_location_list()
                return

            os.remove(save_path)
            self.get_logger().info(f'장소 삭제 완료: {save_path}')
            self.publish_storage_event('deleted', place_name, save_path)
            self.publish_location_list()

        except Exception as e:
            self.get_logger().error(f'삭제 실패: {e}')
            self.publish_storage_event('delete_failed', '', str(e))

    def publish_location_list(self):
        locations = []
        for file_name in sorted(os.listdir(self.save_dir)):
            if not file_name.endswith('.json'):
                continue

            file_path = os.path.join(self.save_dir, file_name)
            try:
                with open(file_path, 'r', encoding='utf-8') as f:
                    data = json.load(f)
                locations.append(self.normalize_location(data, file_name))
            except Exception as e:
                self.get_logger().warn(f'장소 파일을 읽지 못했습니다: {file_path}, error={e}')

        payload = {
            'locations': locations,
            'count': len(locations),
            'save_dir': self.save_dir,
        }
        msg = String()
        msg.data = json.dumps(payload, ensure_ascii=False)
        self.location_list_publisher.publish(msg)
        self.get_logger().info(f'장소 목록 발행 완료: {len(locations)}개')

    def publish_storage_event(self, event, place_name, detail):
        msg = String()
        msg.data = json.dumps({
            'event': event,
            'location_name': place_name,
            'detail': detail,
        }, ensure_ascii=False)
        self.storage_event_publisher.publish(msg)

    def normalize_location(self, data, file_name):
        location_name = data.get('location_name') or data.get('name') or os.path.splitext(file_name)[0]
        pose = data.get('pose') if isinstance(data.get('pose'), dict) else {}
        pixel = data.get('pixel') if isinstance(data.get('pixel'), dict) else {}

        return {
            'id': os.path.splitext(file_name)[0],
            'file_name': file_name,
            'map_id': data.get('map_id', ''),
            'location_name': location_name,
            'category': data.get('category', 'etc'),
            'pose': {
                'x': pose.get('x', data.get('x', 0.0)),
                'y': pose.get('y', data.get('y', 0.0)),
                'z': pose.get('z', data.get('z', 0.0)),
                'yaw': pose.get('yaw', data.get('yaw', 0.0)),
                'yaw_deg': pose.get('yaw_deg', pose.get('yaw', data.get('yaw', 0.0))),
                'yaw_rad': pose.get('yaw_rad', 0.0),
            },
            'pixel': {
                'x': pixel.get('x', data.get('pixel_x', 0.0)),
                'y': pixel.get('y', data.get('pixel_y', 0.0)),
            },
            'memo': data.get('memo', data.get('description', '')),
            'timestamp': data.get('timestamp', ''),
        }

    def path_for_place(self, place_name):
        safe_name = place_name.replace('/', '_').replace(' ', '_')
        return os.path.join(self.save_dir, f'{safe_name}.json')

    def publish_map_list(self):
        maps = []
        if os.path.isdir(self.map_dir):
            for file_name in sorted(os.listdir(self.map_dir)):
                if not file_name.lower().endswith('.png'):
                    continue
                map_id = os.path.splitext(file_name)[0]
                yaml_path = os.path.join(self.map_dir, f'{map_id}.yaml')
                metadata = self.read_map_yaml(yaml_path)
                width, height = self.read_png_size(os.path.join(self.map_dir, file_name))
                maps.append({
                    'map_id': metadata.get('map_id', map_id),
                    'name': metadata.get('name', map_id),
                    'map_url': f'{self.map_http_base_url}/{file_name}?v=1',
                    'resolution': metadata.get('resolution', 0.05),
                    'origin_x': metadata.get('origin_x', -1.27),
                    'origin_y': metadata.get('origin_y', -2.44),
                    'width': width or metadata.get('width', 125.0),
                    'height': height or metadata.get('height', 116.0),
                })

        if not maps:
            maps.append({
                'map_id': 'building_1_floor_1',
                'name': '기본 지도',
                'map_url': f'{self.map_http_base_url}/auto_map.png?v=1',
                'resolution': 0.05,
                'origin_x': -1.27,
                'origin_y': -2.44,
                'width': 125.0,
                'height': 116.0,
            })

        msg = String()
        msg.data = json.dumps({'maps': maps, 'count': len(maps)}, ensure_ascii=False)
        self.map_list_publisher.publish(msg)
        self.get_logger().info(f'지도 목록 발행 완료: {len(maps)}개')

    def read_map_yaml(self, yaml_path):
        metadata = {}
        if not os.path.exists(yaml_path):
            return metadata

        try:
            with open(yaml_path, 'r', encoding='utf-8') as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith('#') or ':' not in line:
                        continue
                    key, value = line.split(':', 1)
                    key = key.strip()
                    value = value.strip().strip('"').strip("'")
                    if key == 'resolution':
                        metadata['resolution'] = float(value)
                    elif key == 'origin':
                        origin = value.strip('[]').split(',')
                        if len(origin) >= 2:
                            metadata['origin_x'] = float(origin[0])
                            metadata['origin_y'] = float(origin[1])
                    elif key in ('map_id', 'name'):
                        metadata[key] = value
        except Exception as e:
            self.get_logger().warn(f'지도 YAML을 읽지 못했습니다: {yaml_path}, error={e}')

        return metadata

    def read_png_size(self, png_path):
        try:
            with open(png_path, 'rb') as f:
                header = f.read(24)
            if header.startswith(b'\x89PNG\r\n\x1a\n') and header[12:16] == b'IHDR':
                width, height = struct.unpack('>II', header[16:24])
                return float(width), float(height)
        except Exception as e:
            self.get_logger().warn(f'PNG 크기를 읽지 못했습니다: {png_path}, error={e}')

        return 0.0, 0.0


def main(args=None):
    rclpy.init(args=args)
    node = SaveLocationNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()


if __name__ == '__main__':
    main()
