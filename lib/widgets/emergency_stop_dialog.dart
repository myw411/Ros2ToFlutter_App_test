// 이 파일의 역할: 긴급 정지 실행 전 반드시 확인을 받는 다이얼로그입니다.

import 'package:flutter/material.dart';

class EmergencyStopDialog extends StatelessWidget {
  const EmergencyStopDialog({super.key, required this.robotName});

  final String robotName;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('긴급 정지 확인'),
      content: Text(
        '$robotName 로봇에 긴급 정지 요청을 보냅니다. 일반 정지와 별도로 처리되며 로컬 상태도 즉시 긴급정지로 변경됩니다.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('취소'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFB91C1C),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('긴급 정지'),
        ),
      ],
    );
  }
}
