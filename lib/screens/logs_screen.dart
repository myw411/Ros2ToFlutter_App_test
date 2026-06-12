// 이 파일의 역할: 좌표/ROS/긴급정지/상태 변경 로그를 필터링해 표시합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_log.dart';
import '../state/app_state.dart';
import '../widgets/log_tile.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.select<AppState, _LogsData>(
      (state) => _LogsData(
        activeFilter: state.activeLogFilter,
        visibleLogs: state.visibleLogs,
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '알림 및 로그',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton.outlined(
                tooltip: data.activeFilter == null ? '전체 지우기' : '현재 옵션 지우기',
                onPressed: context.read<AppState>().clearVisibleLogs,
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('전체'),
                    selected: data.activeFilter == null,
                    onSelected: (_) =>
                        context.read<AppState>().setLogFilter(null),
                  ),
                ),
                for (final type in AppLogType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type.label),
                      selected: data.activeFilter == type,
                      onSelected: (_) =>
                          context.read<AppState>().setLogFilter(type),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [for (final log in data.visibleLogs) LogTile(log: log)],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogsData {
  const _LogsData({required this.activeFilter, required this.visibleLogs});

  final AppLogType? activeFilter;
  final List<AppLog> visibleLogs;

  @override
  bool operator ==(Object other) {
    return other is _LogsData &&
        other.activeFilter == activeFilter &&
        _sameLogList(other.visibleLogs, visibleLogs);
  }

  @override
  int get hashCode => Object.hash(
    activeFilter,
    Object.hashAll(visibleLogs.map((log) => log.id)),
  );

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
