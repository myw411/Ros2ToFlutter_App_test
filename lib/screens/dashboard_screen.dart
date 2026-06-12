// 이 파일의 역할: 전체 로봇/연결 상태와 최근 알림을 보여주는 메인 대시보드입니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/log_tile.dart';
import '../widgets/robot_card.dart';
import '../widgets/summary_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return _ScreenPadding(
      child: ListView(
        children: [
          _Header(state: state),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 760;
              return GridView.count(
                crossAxisCount: wide ? 4 : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: wide ? 1.55 : 1.7,
                children: [
                  SummaryCard(
                    title: '전체 로봇',
                    value: '${state.totalRobots}',
                    icon: Icons.smart_toy_rounded,
                    color: const Color(0xFF1E3A8A),
                  ),
                  SummaryCard(
                    title: '운행 중',
                    value: '${state.movingRobots}',
                    icon: Icons.near_me_rounded,
                    color: const Color(0xFF16A34A),
                  ),
                  SummaryCard(
                    title: '대기 중',
                    value: '${state.standbyRobots}',
                    icon: Icons.hourglass_empty_rounded,
                    color: const Color(0xFF2563EB),
                  ),
                  SummaryCard(
                    title: '오류/긴급정지',
                    value: '${state.errorRobots}',
                    icon: Icons.warning_rounded,
                    color: const Color(0xFFEF4444),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            '로봇 상태',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          for (final robot in state.robots) RobotCard(robot: robot),
          const SizedBox(height: 24),
          Text(
            '최근 알림',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          for (final log in state.logs.take(4)) LogTile(log: log),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '로봇 현황',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        _StatePill(label: 'ROS', ready: state.rosConnected),
        const SizedBox(width: 8),
        _StatePill(label: '지도', ready: state.mapServerReady),
      ],
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill({required this.label, required this.ready});

  final String label;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(
        ready ? Icons.check_circle_rounded : Icons.pending_rounded,
        size: 18,
      ),
      label: Text('$label ${ready ? '연결됨' : '대기'}'),
      backgroundColor: ready
          ? const Color(0xFFEFF6FF)
          : const Color(0xFFFFFBEB),
    );
  }
}

class _ScreenPadding extends StatelessWidget {
  const _ScreenPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(20), child: child);
  }
}
