// 이 파일의 역할: 큰 화면에서는 좌측 사이드바, 작은 화면에서는 Drawer로 쓰는 메뉴입니다.

import 'package:flutter/material.dart';

import '../config/default_config.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onAdminSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onAdminSelected;

  @override
  Widget build(BuildContext context) {
    final items = [
      _SidebarItem(Icons.dashboard_rounded, '대시보드'),
      _SidebarItem(Icons.travel_explore_rounded, '지도별 장소 보기'),
      _SidebarItem(Icons.add_location_alt_rounded, '장소 저장'),
      _SidebarItem(Icons.precision_manufacturing_rounded, '로봇 관리'),
      _SidebarItem(Icons.sports_esports_rounded, '원격 제어'),
      _SidebarItem(Icons.notifications_active_rounded, '알림 및 로그'),
      _SidebarItem(Icons.settings_rounded, '설정'),
    ];

    return Container(
      width: 250,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E3A8A),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.smart_toy_rounded, color: Colors.white),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  DefaultConfig.appName,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          for (var i = 0; i < items.length; i++)
            _SidebarButton(
              item: items[i],
              selected: selectedIndex == i,
              onTap: () => onDestinationSelected(i),
            ),
          const Spacer(),
          Material(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onAdminSelected,
              child: Container(
                padding: const EdgeInsets.all(14),
                child: const Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Color(0xFF1E3A8A),
                      child: Text(
                        'AD',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '관리자',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'admin@vica.local',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem {
  const _SidebarItem(this.icon, this.label);

  final IconData icon;
  final String label;
}

class _SidebarButton extends StatelessWidget {
  const _SidebarButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _SidebarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFF1E3A8A) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  color: selected ? Colors.white : const Color(0xFF64748B),
                ),
                const SizedBox(width: 12),
                Text(
                  item.label,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF0F172A),
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
