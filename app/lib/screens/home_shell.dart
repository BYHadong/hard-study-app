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

  static const _destinations = [
    (icon: Icons.bolt_rounded, label: '홈 · 미션'),
    (icon: Icons.menu_book_rounded, label: '교재 · AI'),
    (icon: Icons.error_outline_rounded, label: '오답 노트'),
    (icon: Icons.bar_chart_rounded, label: '팩폭 통계'),
    (icon: Icons.settings_rounded, label: '설정 · 동기화'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 840;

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

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.shield_moon_rounded, color: AppTheme.primaryBright, size: 22),
            SizedBox(width: 8),
            Text('Hard Study Gate', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        actions: [
          if (c.silentMode)
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.warning.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                children: [
                  Icon(Icons.volume_off_rounded, size: 14, color: AppTheme.warning),
                  SizedBox(width: 4),
                  Text('무음 모드', style: TextStyle(fontSize: 12, color: AppTheme.warning, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (i) => setState(() => _selectedIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: _destinations
                      .map((d) => NavigationRailDestination(icon: Icon(d.icon), label: Text(d.label)))
                      .toList(),
                ),
                const VerticalDivider(width: 1, color: AppTheme.surfaceBorder),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: _destinations
                  .map((d) => NavigationDestination(icon: Icon(d.icon), label: d.label))
                  .toList(),
            ),
    );
  }
}
