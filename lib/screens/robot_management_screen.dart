// 이 파일의 역할: 로봇 목록과 상태 변경 UI를 제공합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/robot.dart';
import '../models/robot_status.dart';
import '../state/app_state.dart';
import '../widgets/robot_card.dart';

class RobotManagementScreen extends StatelessWidget {
  const RobotManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final robots = context.select<AppState, List<Robot>>(
      (state) => state.robots,
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text(
            '로봇 관리',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text('ROS2 /robot_status 메시지를 수신하면 실제 로봇 상태로 교체됩니다.'),
          const SizedBox(height: 16),
          for (final robot in robots)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showRobotDetail(context, robot),
              child: RobotCard(
                robot: robot,
                onStatusChanged: robot.isPlaceholder
                    ? null
                    : (status) => context.read<AppState>().updateRobotStatus(
                        robot.id,
                        status,
                      ),
              ),
            ),
        ],
      ),
    );
  }

  void _showRobotDetail(BuildContext context, Robot robot) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(robot.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: 'Robot ID', value: robot.id),
            _DetailRow(label: '상태', value: robot.status.label),
            _DetailRow(label: '현재 위치', value: robot.currentLocation),
            _DetailRow(label: '목적지', value: robot.currentGoal),
            _DetailRow(
              label: '마지막 수신',
              value: robot.lastSeen.toIso8601String(),
            ),
            const SizedBox(height: 12),
            Text(
              robot.isPlaceholder
                  ? 'ROS2 /robot_status 메시지가 아직 수신되지 않았습니다. rosbridge 연결, 실제 로봇 상태 publisher 실행 여부, 토픽 이름을 확인하세요.'
                  : '이 정보는 ROS2 /robot_status 메시지를 기준으로 표시됩니다.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
