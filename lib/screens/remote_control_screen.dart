// 이 파일의 역할: 물리 로봇의 직접 제어가 아닌 안전 요청 토픽 기반 원격 제어 UI를 제공합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/robot.dart';
import '../models/robot_status.dart';
import '../state/app_state.dart';
import '../widgets/emergency_stop_dialog.dart';

class RemoteControlScreen extends StatefulWidget {
  const RemoteControlScreen({super.key});

  @override
  State<RemoteControlScreen> createState() => _RemoteControlScreenState();
}

class _RemoteControlScreenState extends State<RemoteControlScreen> {
  String? _selectedRobotId;
  double _speedLimit = 0.6;
  bool _slowMode = true;
  bool _locked = false;

  @override
  Widget build(BuildContext context) {
    final robots = context.select<AppState, List<Robot>>(
      (state) => state.robots,
    );
    final selectedRobot = _resolveRobot(robots);
    final robotReady = !selectedRobot.isPlaceholder;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          Text(
            '원격 제어',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            color: const Color(0xFF1E3A8A),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '현재 제어 대상',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRobot.id,
                    dropdownColor: Colors.white,
                    decoration: const InputDecoration(
                      filled: true,
                      labelText: '로봇 선택',
                    ),
                    items: robots
                        .map(
                          (robot) => DropdownMenuItem(
                            value: robot.id,
                            child: Text('${robot.name} (${robot.id})'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedRobotId = value),
                  ),
                  if (!robotReady) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'ROS2 /robot_status 수신 대기 중입니다.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _ControlButton(
                    icon: Icons.keyboard_arrow_up_rounded,
                    label: '전진',
                    enabled: robotReady && !_locked,
                    onPressed: () => _send('forward'),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _ControlButton(
                        icon: Icons.keyboard_arrow_left_rounded,
                        label: '좌회전',
                        enabled: robotReady && !_locked,
                        onPressed: () => _send('left'),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: IconButton.filledTonal(
                          tooltip: '정지',
                          iconSize: 34,
                          onPressed: !robotReady
                              ? null
                              : () {
                                  _send('stop');
                                  context.read<AppState>().updateRobotStatus(
                                    selectedRobot.id,
                                    RobotStatus.standby,
                                  );
                                },
                          icon: const Icon(Icons.stop_rounded),
                        ),
                      ),
                      _ControlButton(
                        icon: Icons.keyboard_arrow_right_rounded,
                        label: '우회전',
                        enabled: robotReady && !_locked,
                        onPressed: () => _send('right'),
                      ),
                    ],
                  ),
                  _ControlButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: '후진',
                    enabled: robotReady && !_locked,
                    onPressed: () => _send('backward'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '속도 제한',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '${_speedLimit.toStringAsFixed(1)} m/s',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _speedLimit,
                    min: 0.1,
                    max: 1.2,
                    divisions: 11,
                    label: _speedLimit.toStringAsFixed(1),
                    onChanged: (value) => setState(() => _speedLimit = value),
                  ),
                  SwitchListTile(
                    value: _slowMode,
                    title: const Text('저속 모드'),
                    onChanged: (value) => setState(() => _slowMode = value),
                  ),
                  SwitchListTile(
                    value: _locked,
                    title: const Text('조작 잠금'),
                    onChanged: (value) => setState(() => _locked = value),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB91C1C),
              padding: const EdgeInsets.symmetric(vertical: 18),
            ),
            onPressed: !robotReady
                ? null
                : () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (_) =>
                          EmergencyStopDialog(robotName: selectedRobot.name),
                    );
                    if (confirmed == true && context.mounted) {
                      await context.read<AppState>().requestEmergencyStop(
                        selectedRobot.id,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('긴급 정지 요청을 전송했습니다')),
                        );
                      }
                    }
                  },
            icon: const Icon(Icons.warning_amber_rounded),
            label: const Text('긴급 정지'),
          ),
        ],
      ),
    );
  }

  Robot _resolveRobot(List<Robot> robots) {
    return robots.firstWhere(
      (robot) => robot.id == _selectedRobotId,
      orElse: () => robots.first,
    );
  }

  /// 실제 /cmd_vel이 아니라 safety_node가 처리할 요청 토픽으로만 전송합니다.
  Future<void> _send(String command) async {
    final state = context.read<AppState>();
    final robot = _resolveRobot(state.robots);
    if (robot.isPlaceholder) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ROS2 로봇 상태 수신 후 제어할 수 있습니다')),
      );
      return;
    }
    final ok = await state.sendRemoteControlRequest(
      robotId: robot.id,
      command: command,
      speedLimit: _speedLimit,
      slowMode: _slowMode,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? '원격 제어 요청을 전송했습니다' : 'ROS 전송 실패: 서버 연결을 확인하세요'),
        ),
      );
    }
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: 86,
        height: 70,
        child: FilledButton.tonalIcon(
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon, size: 30),
          label: Text(label),
        ),
      ),
    );
  }
}
