// 이 파일의 역할: 알림 및 로그 항목 하나를 표시합니다.

import 'package:flutter/material.dart';

import '../models/app_log.dart';

class LogTile extends StatelessWidget {
  const LogTile({super.key, required this.log});

  final AppLog log;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(log.type);
    return Card(
      elevation: 0,
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_iconFor(log.type), color: color),
        ),
        title: Text(
          log.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(log.message),
        trailing: Text(
          _timeText(log.createdAt),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  static IconData _iconFor(AppLogType type) {
    switch (type) {
      case AppLogType.rosFailure:
      case AppLogType.emergencyStop:
        return Icons.warning_amber_rounded;
      case AppLogType.rosSuccess:
      case AppLogType.locationSaved:
        return Icons.check_circle_outline_rounded;
      case AppLogType.locationDeleted:
        return Icons.delete_outline_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  static Color _colorFor(AppLogType type) {
    switch (type) {
      case AppLogType.rosFailure:
      case AppLogType.emergencyStop:
        return const Color(0xFFEF4444);
      case AppLogType.rosSuccess:
      case AppLogType.locationSaved:
        return const Color(0xFF16A34A);
      default:
        return const Color(0xFF1E3A8A);
    }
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
