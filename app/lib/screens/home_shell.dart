import 'package:material_ui/material_ui.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import 'commander_tab.dart';
import 'materials_tab.dart';
import 'settings_tab.dart';
import 'stats_tab.dart';
import 'wrong_notes_tab.dart';

class HomeShell extends StatefulWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handlePendingTabSwitch);
  }

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handlePendingTabSwitch);
      widget.controller.addListener(_handlePendingTabSwitch);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handlePendingTabSwitch);
    super.dispose();
  }

  void _handlePendingTabSwitch() {
    final target = widget.controller.consumePendingTabIndex();
    if (target != null && target != _selectedIndex && mounted) {
      setState(() => _selectedIndex = target.clamp(0, _destinations.length - 1));
    }
  }

  static const _destinations = [
    (icon: Icons.bolt_rounded, label: '홈 · 미션'),
    (icon: Icons.menu_book_rounded, label: '교재 · AI'),
    (icon: Icons.history_edu_rounded, label: '오답 복습장'),
    (icon: Icons.bar_chart_rounded, label: '팩폭 통계'),
    (icon: Icons.settings_rounded, label: '설정 · Wi-Fi'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final body = switch (_selectedIndex) {
      0 => CommanderTab(
          controller: c,
          onJumpToWrongNotes: () => setState(() => _selectedIndex = 2),
        ),
      1 => MaterialsTab(controller: c),
      2 => WrongNotesTab(
          controller: c,
          onJumpToCommander: () => setState(() => _selectedIndex = 0),
        ),
      3 => StatsTab(controller: c),
      _ => SettingsTab(controller: c),
    };

    if (isWide) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Row(
          children: [
            _buildDesktopSidebar(c),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        titleSpacing: 14,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/app_icon.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'H',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'Hard Study',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, color: AppTheme.textPrimary),
            ),
          ],
        ),
        actions: [
          if (c.silentMode)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.warningSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.warningBorder),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.volume_off_rounded, size: 14, color: AppTheme.warningDark),
                  SizedBox(width: 4),
                  Text('무음', style: TextStyle(fontSize: 12, color: AppTheme.warningDark, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
      body: body,
      bottomNavigationBar: _buildMobileBottomBar(),
    );
  }

  Widget _buildDesktopSidebar(AppController c) {
    final qCount = c.health?.questionCount ?? c.packCount;
    final ssid = c.settings.homeWifiSsid.isNotEmpty ? c.settings.homeWifiSsid : '로컬 PC';

    return Container(
      width: 222,
      color: AppTheme.bg,
      padding: const EdgeInsets.fromLTRB(18, 22, 12, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Mark matching sample_1..4.png
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/app_icon.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Text(
                      'H',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hard Study',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, height: 1.1),
                    ),
                    Text(
                      'Campus Physics Lab',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Full-width horizontal nav pills
          ...List.generate(_destinations.length, (i) {
            final d = _destinations[i];
            final active = _selectedIndex == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Material(
                color: active ? AppTheme.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedIndex = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: active ? Border.all(color: AppTheme.cardBorder, width: 1) : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          d.icon,
                          size: 19,
                          color: active ? AppTheme.primary : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            d.label,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                              color: active ? AppTheme.primary : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          const Spacer(),

          // Bottom sync footer
          Container(
            padding: const EdgeInsets.only(top: 14),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFD5DEE8))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: c.online ? AppTheme.success : AppTheme.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        c.online ? 'PC · 모바일 로컬 동기화됨' : '오프라인 팩 모드',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$ssid · $qCount문항',
                  style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '작업 표시줄 백그라운드 감시 ON',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '트레이로 숨기기',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(2),
                        onPressed: c.hideWindowToTray,
                        icon: const Icon(
                          Icons.vertical_align_bottom_rounded,
                          size: 16,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBottomBar() {
    return NavigationBar(
      key: const Key('mobile_bottom_nav'),
      selectedIndex: _selectedIndex,
      onDestinationSelected: (i) => setState(() => _selectedIndex = i),
      destinations: _destinations
          .map(
            (d) => NavigationDestination(
              icon: Icon(d.icon, color: AppTheme.textMuted),
              selectedIcon: Icon(d.icon, color: AppTheme.primary),
              label: d.label,
            ),
          )
          .toList(),
    );
  }
}
