// 이 파일의 역할: 로봇 목록과 상태 변경 UI를 제공합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/robot_card.dart';

class RobotManagementScreen extends StatelessWidget {
  const RobotManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text('로봇 관리', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('실제 로봇 ID는 initial_data.dart에서 쉽게 수정할 수 있습니다.'),
          const SizedBox(height: 16),
          for (final robot in state.robots)
            RobotCard(
              robot: robot,
              onStatusChanged: (status) => context.read<AppState>().updateRobotStatus(robot.id, status),
            ),
        ],
      ),
    );
  }
}
