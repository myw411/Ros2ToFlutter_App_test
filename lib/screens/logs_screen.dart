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
    final state = context.watch<AppState>();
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
                tooltip: state.activeLogFilter == null ? '전체 지우기' : '현재 옵션 지우기',
                onPressed: state.clearVisibleLogs,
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
                    selected: state.activeLogFilter == null,
                    onSelected: (_) => state.setLogFilter(null),
                  ),
                ),
                for (final type in AppLogType.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type.label),
                      selected: state.activeLogFilter == type,
                      onSelected: (_) => state.setLogFilter(type),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView(
              children: [
                for (final log in state.visibleLogs) LogTile(log: log),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
