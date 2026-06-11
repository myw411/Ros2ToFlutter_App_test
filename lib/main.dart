// 이 파일의 역할: 앱 시작점, Provider 등록, MaterialApp과 화면 전환 쉘을 구성합니다.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/default_config.dart';
import 'screens/dashboard_screen.dart';
import 'screens/logs_screen.dart';
import 'screens/map_management_screen.dart';
import 'screens/remote_control_screen.dart';
import 'screens/robot_management_screen.dart';
import 'screens/settings_screen.dart';
import 'state/app_state.dart';
import 'widgets/app_sidebar.dart';

void main() {
  runApp(const VicaSupervisorApp());
}

class VicaSupervisorApp extends StatelessWidget {
  const VicaSupervisorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: DefaultConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1E3A8A),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF4F7FB),
          cardTheme: CardThemeData(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
        ),
        home: const AppShell(),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  final _screens = const [
    DashboardScreen(),
    MapManagementScreen(),
    RobotManagementScreen(),
    RemoteControlScreen(),
    LogsScreen(),
    SettingsScreen(),
  ];

  final _titles = const [
    '대시보드',
    '지도 관리',
    '로봇 관리',
    '원격 제어',
    '알림 및 로그',
    '설정',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Scaffold(
          appBar: wide
              ? null
              : AppBar(
                  title: Text(_titles[_selectedIndex], style: const TextStyle(fontWeight: FontWeight.w900)),
                  actions: const [
                    Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.notifications_none_rounded),
                    ),
                  ],
                ),
          drawer: wide
              ? null
              : Drawer(
                  child: AppSidebar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (index) {
                      setState(() => _selectedIndex = index);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
          body: Row(
            children: [
              if (wide)
                AppSidebar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) => setState(() => _selectedIndex = index),
                ),
              Expanded(child: _screens[_selectedIndex]),
            ],
          ),
        );
      },
    );
  }
}
