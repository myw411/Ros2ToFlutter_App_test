// 이 파일의 역할: 로봇 목록에서 재사용하는 로봇 상태 카드입니다.

import 'package:flutter/material.dart';

import '../models/robot.dart';
import '../models/robot_status.dart';
import 'status_badge.dart';

class RobotCard extends StatelessWidget {
  const RobotCard({super.key, required this.robot, this.onStatusChanged});

  final Robot robot;
  final ValueChanged<RobotStatus>? onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.smart_toy_rounded,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        robot.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ID: ${robot.id}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: robot.status),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.location_on_outlined,
                  label: '현재 위치',
                  value: robot.currentLocation,
                ),
                _InfoChip(
                  icon: Icons.flag_outlined,
                  label: '목적지',
                  value: robot.currentGoal,
                ),
                _InfoChip(
                  icon: Icons.schedule_outlined,
                  label: '마지막 통신',
                  value: _timeText(robot.lastSeen),
                ),
              ],
            ),
            if (onStatusChanged != null) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<RobotStatus>(
                initialValue: robot.status,
                decoration: const InputDecoration(labelText: '상태 변경'),
                items: RobotStatus.values
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
                onChanged: (status) {
                  if (status != null) {
                    onStatusChanged?.call(status);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _timeText(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return '방금 전';
    }
    if (diff.inHours < 1) {
      return '${diff.inMinutes}분 전';
    }
    return '${diff.inHours}시간 전';
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
        ),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ],
    );
  }
}
