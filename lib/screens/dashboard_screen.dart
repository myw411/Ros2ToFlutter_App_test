// 이 파일의 역할: 전체 로봇/연결 상태와 최근 알림을 보여주는 메인 대시보드입니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_log.dart';
import '../models/robot.dart';
import '../state/app_state.dart';
import '../widgets/log_tile.dart';
import '../widgets/robot_card.dart';
import '../widgets/summary_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.select<AppState, _DashboardData>(
      (state) => _DashboardData(
        rosConnected: state.rosConnected,
        mapServerReady: state.mapServerReady,
        totalRobots: state.totalRobots,
        movingRobots: state.movingRobots,
        standbyRobots: state.standbyRobots,
        errorRobots: state.errorRobots,
        robots: state.robots,
        recentLogs: state.logs.take(4).toList(),
      ),
    );
    return _ScreenPadding(
      child: ListView(
        children: [
          _Header(
            rosConnected: data.rosConnected,
            mapServerReady: data.mapServerReady,
          ),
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
                    value: '${data.totalRobots}',
                    icon: Icons.smart_toy_rounded,
                    color: const Color(0xFF1E3A8A),
                  ),
                  SummaryCard(
                    title: '운행 중',
                    value: '${data.movingRobots}',
                    icon: Icons.near_me_rounded,
                    color: const Color(0xFF16A34A),
                  ),
                  SummaryCard(
                    title: '대기 중',
                    value: '${data.standbyRobots}',
                    icon: Icons.hourglass_empty_rounded,
                    color: const Color(0xFF2563EB),
                  ),
                  SummaryCard(
                    title: '오류/긴급정지',
                    value: '${data.errorRobots}',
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
          for (final robot in data.robots) RobotCard(robot: robot),
          const SizedBox(height: 24),
          Text(
            '최근 알림',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          for (final log in data.recentLogs) LogTile(log: log),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.rosConnected, required this.mapServerReady});

  final bool rosConnected;
  final bool mapServerReady;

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
        _StatePill(label: 'ROS', ready: rosConnected),
        const SizedBox(width: 8),
        _StatePill(label: '지도', ready: mapServerReady),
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

class _DashboardData {
  const _DashboardData({
    required this.rosConnected,
    required this.mapServerReady,
    required this.totalRobots,
    required this.movingRobots,
    required this.standbyRobots,
    required this.errorRobots,
    required this.robots,
    required this.recentLogs,
  });

  final bool rosConnected;
  final bool mapServerReady;
  final int totalRobots;
  final int movingRobots;
  final int standbyRobots;
  final int errorRobots;
  final List<Robot> robots;
  final List<AppLog> recentLogs;

  @override
  bool operator ==(Object other) {
    return other is _DashboardData &&
        other.rosConnected == rosConnected &&
        other.mapServerReady == mapServerReady &&
        other.totalRobots == totalRobots &&
        other.movingRobots == movingRobots &&
        other.standbyRobots == standbyRobots &&
        other.errorRobots == errorRobots &&
        _sameRobotList(other.robots, robots) &&
        _sameLogList(other.recentLogs, recentLogs);
  }

  @override
  int get hashCode => Object.hash(
    rosConnected,
    mapServerReady,
    totalRobots,
    movingRobots,
    standbyRobots,
    errorRobots,
    Object.hashAll(robots.map((robot) => robot.id)),
    Object.hashAll(recentLogs.map((log) => log.id)),
  );

  static bool _sameRobotList(List<Robot> a, List<Robot> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index++) {
      if (a[index].id != b[index].id ||
          a[index].name != b[index].name ||
          a[index].currentLocation != b[index].currentLocation ||
          a[index].currentGoal != b[index].currentGoal ||
          a[index].status != b[index].status ||
          a[index].isPlaceholder != b[index].isPlaceholder) {
        return false;
      }
    }
    return true;
  }

  static bool _sameLogList(List<AppLog> a, List<AppLog> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var index = 0; index < a.length; index++) {
      if (a[index].id != b[index].id) {
        return false;
      }
    }
    return true;
  }
}
