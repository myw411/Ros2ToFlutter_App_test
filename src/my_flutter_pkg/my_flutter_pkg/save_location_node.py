import json
import os

import rclpy
from rclpy.node import Node
from std_msgs.msg import String


class SaveLocationNode(Node):
    def __init__(self):
        super().__init__('save_location_node')

        self.subscription = self.create_subscription(
            String,
            '/save_location',
            self.listener_callback,
            10
        )
	# 플러터에서 찍은 좌표 JSON파일은 아래 경로에 저장해라
	# save JSON file in this path
	# self.save_dir = "/home/myw/ros2_ws/location_data 와 같은 의미.os.path.expanduser함수를 쓰면 사용자 이름이 바뀌어도 자동으로 찾아감 
        self.save_dir = os.path.expanduser('~/ros2_ws/location_data') 
        os.makedirs(self.save_dir, exist_ok=True)

        self.get_logger().info(f'좌표 저장 대기 중... 저장 경로: {self.save_dir}')

    def listener_callback(self, msg):
        try:
            data = json.loads(msg.data)

            place_name = data.get('name', '').strip()
            if not place_name:
                self.get_logger().error('장소 이름이 비어 있습니다.')
                return

            safe_name = place_name.replace('/', '_').replace(' ', '_')
            save_path = os.path.join(self.save_dir, f'{safe_name}.json')

            with open(save_path, 'w', encoding='utf-8') as f:
                json.dump(data, f, ensure_ascii=False, indent=4)

            self.get_logger().info(f'장소 저장 완료: {save_path}')

        except Exception as e:
            self.get_logger().error(f'저장 실패: {e}')


def main(args=None):
    rclpy.init(args=args)
    node = SaveLocationNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()


if __name__ == '__main__':
    main()
