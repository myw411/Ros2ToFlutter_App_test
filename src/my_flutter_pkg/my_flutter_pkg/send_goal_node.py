import json
import math
import os

import rclpy
from rclpy.node import Node
from rclpy.action import ActionClient

from action_msgs.msg import GoalStatus
from nav2_msgs.action import NavigateToPose


class SendGoalNode(Node):
    def __init__(self):
        super().__init__('send_goal_node')

        self.action_client = ActionClient(
            self,
            NavigateToPose,
            'navigate_to_pose'
        )

        self.location_dir = os.path.expanduser('~/ros2_ws/location_data')

        self.get_logger().info(
            f'저장된 장소 좌표 폴더: {self.location_dir}'
        )

    def send_goal(self, place_name):
        safe_name = place_name.strip().replace('/', '_').replace(' ', '_')
        file_path = os.path.join(self.location_dir, f'{safe_name}.json')

        if not os.path.exists(file_path):
            self.get_logger().error(f'JSON 파일을 찾을 수 없습니다: {file_path}')
            return

        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                data = json.load(f)

            pose = data.get('pose') if isinstance(data.get('pose'), dict) else {}
            goal_x = float(pose.get('x', data.get('x', 0.0)))
            goal_y = float(pose.get('y', data.get('y', 0.0)))
            yaw_value = pose.get('yaw_rad', pose.get('yaw', data.get('yaw', 0.0)))
            goal_yaw = float(yaw_value)

            goal_msg = NavigateToPose.Goal()
            goal_msg.pose.header.frame_id = 'map'
            goal_msg.pose.header.stamp = self.get_clock().now().to_msg()

            goal_msg.pose.pose.position.x = goal_x
            goal_msg.pose.pose.position.y = goal_y
            goal_msg.pose.pose.position.z = 0.0

            goal_msg.pose.pose.orientation.z = math.sin(goal_yaw / 2.0)
            goal_msg.pose.pose.orientation.w = math.cos(goal_yaw / 2.0)

            self.get_logger().info(
                f'Nav2 Action 서버 연결 대기 중...'
            )

            if not self.action_client.wait_for_server(timeout_sec=10.0):
                self.get_logger().error(
                    'Nav2 navigate_to_pose Action 서버를 찾을 수 없습니다. Nav2가 active 상태인지 확인하세요.'
                )
                return

            self.get_logger().info(
                f'{place_name}으로 이동 목표 전송: x={goal_x:.2f}, y={goal_y:.2f}, yaw={goal_yaw:.2f}'
            )

            send_goal_future = self.action_client.send_goal_async(
                goal_msg,
                feedback_callback=self.feedback_callback
            )

            rclpy.spin_until_future_complete(self, send_goal_future)
            goal_handle = send_goal_future.result()

            if not goal_handle.accepted:
                self.get_logger().error('Nav2가 목표를 거부했습니다. 좌표가 벽이나 장애물 위인지 확인하세요.')
                return

            self.get_logger().info('목표가 수락되었습니다. 이동을 시작합니다.')

            result_future = goal_handle.get_result_async()
            rclpy.spin_until_future_complete(self, result_future)

            result = result_future.result()

            if result.status == GoalStatus.STATUS_SUCCEEDED:
                self.get_logger().info(f'{place_name} 도착 성공')
            else:
                self.get_logger().warn(
                    f'이동이 완료되지 않았습니다. status={result.status}'
                )

        except Exception as e:
            self.get_logger().error(f'목표 전송 중 오류 발생: {e}')

    def feedback_callback(self, feedback_msg):
        feedback = feedback_msg.feedback
        distance = feedback.distance_remaining

        self.get_logger().info(
            f'남은 거리: {distance:.2f} m'
        )


def main(args=None):
    rclpy.init(args=args)
    node = SendGoalNode()

    try:
        while rclpy.ok():
            place_name = input('이동할 장소 이름 입력, 종료는 q: ').strip()

            if place_name.lower() == 'q':
                break

            if not place_name:
                print('장소 이름을 입력하세요.')
                continue

            node.send_goal(place_name)

    except KeyboardInterrupt:
        pass

    node.destroy_node()
    rclpy.shutdown()


if __name__ == '__main__':
    main()
