// 이 파일의 역할: 선택된 장소의 ROS 전송 JSON 미리보기를 표시하고 복사/검증/전송 버튼을 제공합니다.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class JsonPreviewCard extends StatelessWidget {
  const JsonPreviewCard({
    super.key,
    required this.jsonText,
    required this.onSend,
  });

  final String jsonText;
  final Future<bool> Function() onSend;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'JSON 미리보기',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'JSON 복사',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: jsonText));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('JSON을 복사했습니다')),
                      );
                    }
                  },
                ),
                IconButton(
                  tooltip: 'JSON 검증',
                  icon: const Icon(Icons.fact_check_outlined),
                  onPressed: () {
                    try {
                      jsonDecode(jsonText);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('JSON 형식이 올바릅니다')),
                      );
                    } catch (_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('JSON 파싱 실패')),
                      );
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                jsonText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () async {
                final ok = await onSend();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok ? 'ROS로 좌표를 전송했습니다' : 'ROS 전송 실패: 서버 연결을 확인하세요',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.send_rounded),
              label: const Text('ROS로 전송'),
            ),
          ],
        ),
      ),
    );
  }
}
