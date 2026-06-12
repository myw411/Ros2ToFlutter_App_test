// 이 파일의 역할: 네트워크 주소와 지도 ID를 수정하고 좌표 보정값을 확인하는 설정 화면입니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_settings.dart';
import '../state/app_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _mapUrlController;
  late TextEditingController _rosbridgeUrlController;
  late TextEditingController _mapIdController;
  late TextEditingController _adminController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = context.read<AppState>().settings;
    _mapUrlController = TextEditingController(text: settings.mapUrl);
    _rosbridgeUrlController = TextEditingController(
      text: settings.rosbridgeUrl,
    );
    _mapIdController = TextEditingController(text: settings.mapId);
    _adminController = TextEditingController(text: settings.adminName);
  }

  @override
  void dispose() {
    _mapUrlController.dispose();
    _rosbridgeUrlController.dispose();
    _mapIdController.dispose();
    _adminController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.select<AppState, AppSettings>(
      (state) => state.settings,
    );
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text(
            '설정',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '계정 정보',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _adminController,
                    decoration: const InputDecoration(labelText: '관리자 정보'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '네트워크 및 ROS',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _mapUrlController,
                    decoration: const InputDecoration(labelText: '지도 이미지 URL'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _rosbridgeUrlController,
                    decoration: const InputDecoration(
                      labelText: 'ROS Bridge 주소',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _mapIdController,
                    decoration: const InputDecoration(labelText: 'map_id'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            elevation: 0,
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 16),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              title: Text(
                '고급 설정',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '좌표 보정값 (앱에서 찍은 위치를 ROS 좌표로 변환하는 보정 값)',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _CalibrationRow(
                  label: 'mapResolution(meter/pixel)',
                  value: settings.mapResolution,
                ),
                _CalibrationRow(
                  label: 'mapOriginX',
                  value: settings.mapOriginX,
                ),
                _CalibrationRow(
                  label: 'mapOriginY',
                  value: settings.mapOriginY,
                ),
                _CalibrationRow(
                  label: 'originalMapWidth',
                  value: settings.originalMapWidth,
                ),
                _CalibrationRow(
                  label: 'originalMapHeight',
                  value: settings.originalMapHeight,
                ),
                _CalibrationRow(
                  label: 'uiMapWidth',
                  value: settings.uiMapWidth,
                ),
                _CalibrationRow(
                  label: 'uiMapHeight',
                  value: settings.uiMapHeight,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () => _save(settings),
            icon: const Icon(Icons.save_rounded),
            label: const Text('저장'),
          ),
        ],
      ),
    );
  }

  /// 수정 가능한 네트워크 설정을 AppState에 저장합니다.
  void _save(AppSettings current) {
    final next = current.copyWith(
      mapUrl: _mapUrlController.text.trim(),
      rosbridgeUrl: _rosbridgeUrlController.text.trim(),
      mapId: _mapIdController.text.trim(),
      adminName: _adminController.text.trim(),
    );
    context.read<AppState>().updateSettings(next);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('설정이 저장되었습니다')));
  }
}

class _CalibrationRow extends StatelessWidget {
  const _CalibrationRow({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          Text(
            value.toString(),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
