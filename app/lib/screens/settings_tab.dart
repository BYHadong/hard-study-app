import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../models/presets.dart';
import '../services/app_controller.dart';
import '../services/win32_file_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/ime_safe_text_field.dart';
import '../widgets/ollama_setup_card.dart';

class SettingsTab extends StatefulWidget {
  final AppController controller;

  const SettingsTab({super.key, required this.controller});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final Set<String> _disabledExes = {};
  final Set<String> _detectedExesLower = {};
  List<ScannedGame> _scannedGames = const [];
  bool _scanningGames = false;
  bool _keepAliveZero = true;
  bool _enforceThreeSources = true;

  @override
  void initState() {
    super.initState();
    _runBackgroundGameScan();
  }

  Future<void> _runBackgroundGameScan() async {
    if (kIsWeb || !Platform.isWindows) return;
    if (_scanningGames) return;
    _scanningGames = true;
    try {
      final scanned = await scanInstalledAndRunningGames();
      if (!mounted) return;
      setState(() {
        _scannedGames = scanned;
        _detectedExesLower
          ..clear()
          ..addAll(extractExeNamesLower(scanned));
      });
    } finally {
      _scanningGames = false;
    }
  }

  Future<void> _pickExeFile() async {
    final fullPath = await pickWindowsExeFile();
    if (fullPath == null || fullPath.trim().isEmpty || !mounted) return;
    final exe = fullPath.split(RegExp(r'[\\/]')).last.trim();
    if (exe.isEmpty) return;
    final current = widget.controller.settings.watchedGameExes;
    if (current.any((e) => e.toLowerCase() == exe.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$exe 는 이미 감시 목록에 있습니다.')),
      );
      return;
    }
    await _updateSettings(watchedGameExes: [...current, exe]);
  }

  Future<void> _openGamePresetAndScanModal() async {
    if (kIsWeb || !Platform.isWindows) {
      // Still allow choosing presets on Android/tests
    } else if (_scannedGames.isEmpty && !_scanningGames) {
      await _runBackgroundGameScan();
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final current = widget.controller.settings.watchedGameExes;
          final currentLower = current.map((e) => e.toLowerCase()).toSet();

          Future<void> toggleExe(String exe) async {
            final lower = exe.toLowerCase();
            final next = List<String>.from(widget.controller.settings.watchedGameExes);
            if (next.any((e) => e.toLowerCase() == lower)) {
              next.removeWhere((e) => e.toLowerCase() == lower);
            } else {
              next.add(exe);
            }
            await _updateSettings(watchedGameExes: next);
            setDialogState(() {});
          }

          return AlertDialog(
            title: const Text(
              '인기 게임 · 내 PC 스캔 추가',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            content: SizedBox(
              width: 560,
              height: 460,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '인기 한국 게임 프리셋',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kPopularGamePresets.map((p) {
                        final added = currentLower.contains(p.exe.toLowerCase());
                        final detected = _detectedExesLower.contains(p.exe.toLowerCase());
                        return FilterChip(
                          selected: added,
                          onSelected: (_) => toggleExe(p.exe),
                          label: Text(
                            detected ? '${p.label} (${p.exe}) ✓' : '${p.label} (${p.exe})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: added ? AppTheme.primary : AppTheme.textPrimary,
                            ),
                          ),
                          selectedColor: const Color(0xFFEFF6FF),
                          checkmarkColor: AppTheme.primary,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '내 PC 설치 · 실행 감지됨',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                          ),
                        ),
                        if (!kIsWeb && Platform.isWindows)
                          TextButton.icon(
                            onPressed: () async {
                              await _runBackgroundGameScan();
                              setDialogState(() {});
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 15),
                            label: const Text('다시 스캔', style: TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_scannedGames.isEmpty)
                      const Text(
                        '감지된 게임 실행 파일이 없습니다. [파일 찾아보기 (.exe)]로 직접 추가할 수 있습니다.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      )
                    else
                      ..._scannedGames.take(40).map((g) {
                        final added = currentLower.contains(g.exe.toLowerCase());
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                          title: Text(
                            g.exe,
                            style: const TextStyle(fontFamily: 'Consolas', fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            g.source == 'running' ? '현재 실행 중' : g.label,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          trailing: added
                              ? const Chip(label: Text('추가됨', style: TextStyle(fontSize: 11)))
                              : OutlinedButton(
                                  onPressed: () => toggleExe(g.exe),
                                  child: const Text('추가', style: TextStyle(fontSize: 12)),
                                ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('닫기'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _updateSettings({
    String? homeWifiSsid,
    List<String>? blockedDomains,
    List<String>? watchedGameExes,
  }) async {
    final s = widget.controller.settings;
    final updated = AppSettingsModel(
      homeWifiSsid: homeWifiSsid ?? s.homeWifiSsid,
      blockedDomains: blockedDomains ?? s.blockedDomains,
      blockedAndroidPackages: s.blockedAndroidPackages,
      watchedGameExes: watchedGameExes ?? s.watchedGameExes,
      unlockMinutes: s.unlockMinutes,
      ollamaModel: s.ollamaModel,
      interestTags: s.interestTags,
    );
    final ok = await widget.controller.saveSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '설정이 서버와 동기화되었습니다.' : '로컬에만 저장되었습니다. (오프라인)')),
    );
  }

  Future<void> _openUrlDialog() async {
    final ctrl = TextEditingController(text: widget.controller.api.baseUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('백엔드 서버 URL 설정', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Windows 기본: http://127.0.0.1:8765\nAndroid LAN: http://192.168.x.x:8765',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 12),
              ImeSafeTextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'Server URL'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('취소')),
          ElevatedButton(
            onPressed: () async {
              final connected = await widget.controller.saveBackendUrl(ctrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop(connected);
            },
            child: const Text('연결 테스트'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || ok == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '백엔드 연결 성공!' : '연결 실패: 주소와 서버 실행 여부를 확인하세요.')),
    );
  }

  Future<void> _openAddTextDialog({
    required String title,
    required String label,
    required String hint,
    required Future<void> Function(String value) onSubmit,
  }) async {
    final ctrl = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 380,
          child: ImeSafeTextField(
            controller: ctrl,
            autofocus: true,
            decoration: InputDecoration(labelText: label, hintText: hint),
            onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('취소')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('추가'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (value != null && value.isNotEmpty) {
      await onSubmit(value);
    }
  }

  Future<void> _openEditSsidDialog() async {
    final ctrl = TextEditingController(text: widget.controller.settings.homeWifiSsid);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('집 Wi-Fi SSID 설정', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: SizedBox(
          width: 360,
          child: ImeSafeTextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Home Wi-Fi SSID',
              hintText: '예: Home_5G',
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('취소')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (value != null) {
      await _updateSettings(homeWifiSsid: value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPc = constraints.maxWidth >= 900;

        if (!isPc) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMobileHeader(),
                if (!kIsWeb && (Platform.isWindows || widget.controller.windowsSystemStatus.supported)) ...[
                  const SizedBox(height: 12),
                  _buildWindowsStartupAndTrayCard(),
                ],
                const SizedBox(height: 12),
                _buildDomainsCard(),
                const SizedBox(height: 12),
                _buildGamesCard(),
                const SizedBox(height: 12),
                _buildWifiGateCard(isPc: false),
                const SizedBox(height: 12),
                _buildOfflinePackCard(),
                const SizedBox(height: 12),
                _buildAiPolicyCard(),
              ],
            ),
          );
        }

        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          margin: const EdgeInsets.fromLTRB(6, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE3EC)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildPcHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            _buildDomainsCard(),
                            const SizedBox(height: 14),
                            _buildGamesCard(),
                          ],
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          children: [
                            _buildWindowsStartupAndTrayCard(),
                            const SizedBox(height: 14),
                            _buildWifiGateCard(isPc: true),
                            const SizedBox(height: 14),
                            _buildOfflinePackCard(),
                            const SizedBox(height: 14),
                            _buildAiPolicyCard(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPcHeader() {
    final online = widget.controller.online;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.hairline)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '설정 · 집 Wi-Fi & 게이트키퍼',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.4),
                ),
                SizedBox(height: 3),
                Text(
                  'PC · Chrome · Android 간 차단 규칙과 오프라인 초경량 문제 팩 동기화를 한 곳에서 관리합니다',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: online ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: online ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: online ? AppTheme.success : AppTheme.danger,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  online ? '모든 기기 로컬 동기화 정상' : '오프라인 모드',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: online ? AppTheme.success : AppTheme.danger,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: _openUrlDialog,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.textPrimary,
              backgroundColor: AppTheme.surfaceElevated,
              side: const BorderSide(color: AppTheme.surfaceBorder),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
            ),
            icon: const Icon(Icons.dns_outlined, size: 16, color: AppTheme.primary),
            label: const Text('서버 URL 설정', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader() {
    final online = widget.controller.online;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE3EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('설정 · Wi-Fi & 게이트키퍼', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: online ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  online ? '동기화 정상' : '오프라인',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: online ? AppTheme.success : AppTheme.danger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _openUrlDialog,
              icon: const Icon(Icons.dns_outlined, size: 18, color: AppTheme.primary),
              label: Text('서버 URL 설정 (${widget.controller.api.baseUrl})'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDomainsCard() {
    final domains = widget.controller.settings.blockedDomains;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Chrome 차단 도메인 & 에스컬레이션 규칙',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              _miniPill('${domains.length}개 도메인 감시', AppTheme.primary, const Color(0xFFEFF6FF), const Color(0xFFBFDBFE)),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            '방문 횟수가 누적될수록 요구 문제 수가 단계적으로 증가합니다. 자정에 자동으로 1차로 초기화됩니다.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ...domains.map(
                (domain) => InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    final next = List<String>.from(domains)..remove(domain);
                    _updateSettings(blockedDomains: next);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.surfaceBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          domain,
                          style: const TextStyle(fontFamily: 'Consolas', fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.close_rounded, size: 14, color: Color(0xFF64748B)),
                      ],
                    ),
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _openAddTextDialog(
                  title: '차단 도메인 추가',
                  label: '도메인',
                  hint: '예: twitch.tv',
                  onSubmit: (v) async {
                    final cleaned = v.toLowerCase().trim();
                    if (cleaned.isEmpty || domains.contains(cleaned)) return;
                    await _updateSettings(blockedDomains: [...domains, cleaned]);
                  },
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.primary, width: 1.2),
                  ),
                  child: const Text(
                    '+ 도메인 추가',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.primary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Categorized 1-click toggle chips (영상·스트리밍, OTT·애니, 커뮤니티·SNS incl. kone.gg)
          ...kPopularDomainCategories.map(
            (cat) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat.title,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: cat.domains.map((preset) {
                      final active = domains.any((d) => d.toLowerCase() == preset.domain.toLowerCase());
                      return FilterChip(
                        selected: active,
                        onSelected: (_) {
                          final next = List<String>.from(domains);
                          if (active) {
                            next.removeWhere((d) => d.toLowerCase() == preset.domain.toLowerCase());
                          } else {
                            next.add(preset.domain);
                          }
                          _updateSettings(blockedDomains: next);
                        },
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          preset.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: active ? AppTheme.primary : AppTheme.textPrimary,
                          ),
                        ),
                        selectedColor: const Color(0xFFEFF6FF),
                        checkmarkColor: AppTheme.primary,
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              Expanded(
                child: _EscalationBox(
                  level: '1차 방문',
                  value: '1문제 통과',
                  bg: AppTheme.surface,
                  border: AppTheme.surfaceBorder,
                  levelColor: Color(0xFF64748B),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('→', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF64748B))),
              ),
              Expanded(
                child: _EscalationBox(
                  level: '2차 방문',
                  value: '2문제 통과',
                  bg: Color(0xFFEFF6FF),
                  border: Color(0xFF93C5FD),
                  levelColor: AppTheme.primary,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('→', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF64748B))),
              ),
              Expanded(
                child: _EscalationBox(
                  level: '3차+ 방문',
                  value: '3문제 통과',
                  bg: Color(0xFFFFFBEB),
                  border: Color(0xFFFCD34D),
                  levelColor: Color(0xFFB45309),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGamesCard() {
    final exes = widget.controller.settings.watchedGameExes;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Windows 게임 확인 알림 .exe 목록',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              _miniPill('✓ 최상위 고정(Always On Top) 커스텀 경고창 활성', AppTheme.success, const Color(0xFFECFDF5), const Color(0xFFA7F3D0)),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            '게임을 강제로 끄지 않고, 실행 감지 시 퀴즈 1세트 전환을 권유하는 부드러운 확인 알림만 표시합니다.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 12),
          if (exes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '감시 중인 게임 프로세스가 없습니다.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
              ),
            )
          else
            ...exes.map((exe) {
              final enabled = !_disabledExes.contains(exe);
              final friendly = gameDisplayName(exe);
              final detected = _detectedExesLower.contains(exe.toLowerCase());
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppTheme.hairline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (friendly != null)
                                Text(
                                  friendly,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(color: AppTheme.surfaceBorder),
                                ),
                                child: Text(
                                  exe,
                                  style: const TextStyle(fontFamily: 'Consolas', fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                                ),
                              ),
                              if (detected)
                                _miniPill('✓ 설치 감지됨', AppTheme.success, const Color(0xFFECFDF5), const Color(0xFFA7F3D0)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            enabled ? '알림 유예: 1시간 무음 모드 연동' : '일시 비활성화됨',
                            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: enabled,
                      activeTrackColor: AppTheme.primary,
                      onChanged: (v) => setState(() {
                        if (v) {
                          _disabledExes.remove(exe);
                        } else {
                          _disabledExes.add(exe);
                        }
                      }),
                    ),
                    IconButton(
                      tooltip: '목록에서 제거',
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final next = List<String>.from(exes)..remove(exe);
                        _updateSettings(watchedGameExes: next);
                      },
                      icon: const Icon(Icons.close_rounded, size: 17, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppTheme.hairline)),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!kIsWeb && (Platform.isWindows || widget.controller.windowsSystemStatus.supported))
                  OutlinedButton.icon(
                    key: const Key('preview_game_alert_button'),
                    onPressed: () async {
                      final msg = await widget.controller.previewGameAlert();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF93C5FD)),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.notifications_active_outlined, size: 15, color: AppTheme.primary),
                    label: const Text('경고창 미리보기 테스트', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                if (!kIsWeb && Platform.isWindows)
                  OutlinedButton.icon(
                    onPressed: _pickExeFile,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      backgroundColor: AppTheme.surface,
                      side: const BorderSide(color: AppTheme.surfaceBorder),
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.folder_open_rounded, size: 15, color: AppTheme.primary),
                    label: const Text('파일 찾아보기 (.exe)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ElevatedButton.icon(
                  onPressed: _openGamePresetAndScanModal,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEFF6FF),
                    foregroundColor: AppTheme.primary,
                    elevation: 0,
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.sports_esports_rounded, size: 16, color: AppTheme.primary),
                  label: const Text('인기 게임 · 내 PC 스캔 추가', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                OutlinedButton(
                  onPressed: () => _openAddTextDialog(
                    title: '게임 프로세스(.exe) 추가',
                    label: '프로세스 이름',
                    hint: '예: GenshinImpact.exe',
                    onSubmit: (v) async {
                      if (v.isEmpty || exes.contains(v)) return;
                      await _updateSettings(watchedGameExes: [...exes, v]);
                    },
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    backgroundColor: AppTheme.surface,
                    side: const BorderSide(color: AppTheme.surfaceBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('+ 직접 입력', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWindowsStartupAndTrayCard() {
    final sys = widget.controller.windowsSystemStatus;
    final runCmd = sys.startupCommand.isNotEmpty
        ? sys.startupCommand
        : r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run\HardStudyApp --background';

    void showLockedNotice() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('강제 학습 정책: Windows 시작 시 자동 실행 옵션은 해제할 수 없도록 잠겨 있습니다.'),
        ),
      );
    }

    return Container(
      key: const Key('windows_startup_tray_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Windows 시작 프로그램 & 백그라운드 상시 감시',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              _miniPill(
                '● 트레이 백그라운드 작동 중',
                const Color(0xFF047857),
                const Color(0xFFECFDF5),
                const Color(0xFFA7F3D0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Locked mandatory auto-start row
          Material(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: showLockedNotice,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Windows 부팅 시 자동 실행',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                              ),
                              Text(
                                '🔒 강제 고정 · 해제 불가',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppTheme.primary),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text(
                            'PC를 켜면 작업 표시줄 트레이에서 게임·웹 학습 게이트 감시가 자동으로 시작됩니다.',
                            style: TextStyle(fontSize: 11.5, color: Color(0xFF334155), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Switch(
                      key: const Key('mandatory_startup_switch'),
                      value: true,
                      onChanged: null,
                      thumbColor: WidgetStateProperty.all(Colors.white),
                      trackColor: WidgetStateProperty.all(AppTheme.primary),
                      trackOutlineColor: WidgetStateProperty.all(AppTheme.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Close-to-tray row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '창 닫기(✕) 시 작업 표시줄 트레이로 숨기기',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '🔒 상시 유지 · 트레이 아이콘 클릭으로 언제든 복원',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  key: const Key('hide_to_tray_button'),
                  onPressed: widget.controller.hideWindowToTray,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppTheme.primary,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF93C5FD)),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  ),
                  icon: const Icon(Icons.visibility_off_outlined, size: 15),
                  label: const Text('지금 트레이로 숨기기', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            runCmd,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Consolas', fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildWifiGateCard({required bool isPc}) {
    final c = widget.controller;
    final gate = c.gateStatus;
    final configuredSsid = c.settings.homeWifiSsid.isEmpty ? '미설정 (Home_5G 등 입력)' : c.settings.homeWifiSsid;
    final isMatched = gate.supported &&
        gate.currentSsid != null &&
        c.settings.homeWifiSsid.isNotEmpty &&
        gate.currentSsid == c.settings.homeWifiSsid;

    final leftBox = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: AppTheme.success),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.wifi_rounded, size: 16, color: Color(0xFF065F46)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  isMatched
                                      ? '현재 Wi-Fi: ${gate.currentSsid} ✓ 일치'
                                      : '현재 설정 Wi-Fi: $configuredSsid',
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF065F46)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '모바일 게이트 활성 · 외출 시(다른 Wi-Fi / LTE·5G) 자동으로 비활성화됩니다.',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF047857), height: 1.4),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _openEditSsidDialog,
                            child: const Text(
                              'SSID 수정하기',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _permRow('위치 권한 (SSID 확인)', gate.supported ? (gate.currentSsid != null) : true),
        const SizedBox(height: 6),
        _permRow('앱 사용 접근 권한', gate.supported ? gate.hasUsageStatsPermission : true),
        const SizedBox(height: 6),
        _permRow('다른 앱 위에 표시', gate.supported ? gate.hasOverlayPermission : true),
        if (!isPc && gate.supported) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: c.gateBridge.openUsageStatsSettings,
                child: const Text('사용 기록 권한'),
              ),
              OutlinedButton(
                onPressed: c.gateBridge.openOverlaySettings,
                child: const Text('오버레이 권한'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => c.toggleAndroidWatcher(!gate.watcherRunning),
              icon: Icon(gate.watcherRunning ? Icons.stop_rounded : Icons.play_arrow_rounded, color: Colors.white),
              label: Text(gate.watcherRunning ? '집 Wi-Fi 감시 중지' : '집 Wi-Fi 감시 시작'),
            ),
          ),
        ],
      ],
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Android 집 Wi-Fi 전용 게이트',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              _miniPill(
                gate.watcherRunning || !gate.supported ? '활성 상태' : '대기 중',
                AppTheme.success,
                const Color(0xFFECFDF5),
                const Color(0xFFA7F3D0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!isPc)
            leftBox
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: leftBox),
                const SizedBox(width: 14),
                _buildAndroidMiniPreview(c.settings.homeWifiSsid.isEmpty ? 'Home_5G' : c.settings.homeWifiSsid),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAndroidMiniPreview(String ssid) {
    return Container(
      width: 196,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 5),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.hairline)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('● $ssid', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.success)),
                  const Text('게이트 ON', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppTheme.success)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'YouTube 열기 전\n1문제만 풀어볼까요?',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, height: 1.3),
            ),
            const SizedBox(height: 4),
            const Text(
              '외출 중엔 자동 해제됩니다',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Text('퀴즈 풀고 열기', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: AppTheme.surfaceBorder),
              ),
              child: const Text('1시간 무음', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textSecondary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _permRow(String label, bool ok) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
          Text(
            ok ? '✓ 허용됨' : '확인 필요',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: ok ? AppTheme.success : AppTheme.warning,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflinePackCard() {
    final c = widget.controller;
    final kbNum = c.packBytes / 1024;
    final kb = kbNum.toStringAsFixed(1);
    final ratio = (kbNum / 1024).clamp(0.02, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '초경량 오프라인 문제 팩 동기화',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              OutlinedButton(
                onPressed: c.syncing
                    ? null
                    : () async {
                        final msg = await c.downloadOfflinePack(limit: 150);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textPrimary,
                  backgroundColor: AppTheme.surface,
                  side: const BorderSide(color: AppTheme.surfaceBorder),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(c.syncing ? '동기화 중...' : '지금 동기화', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  children: [
                    TextSpan(text: '$kb KB / 1,024 KB '),
                    const TextSpan(text: '(1 MB 미만)', style: TextStyle(color: AppTheme.success)),
                  ],
                ),
              ),
              Text(
                '검증 출처 포함 ${c.packCount}문항 동기화됨',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 9,
              backgroundColor: AppTheme.hairline,
              color: AppTheme.success,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            c.packUpdatedAt != null
                ? '마지막 동기화: ${c.packUpdatedAt!.split('T').first} · Wi-Fi 로컬 LAN 직접 전송 (클라우드 비용 0원)'
                : 'Wi-Fi 로컬 LAN 직접 전송 (클라우드 비용 0원)',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
          if (c.pendingSyncCount > 0) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: c.syncing
                    ? null
                    : () async {
                        final msg = await c.uploadPendingSync();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                      },
                icon: const Icon(Icons.upload_rounded, size: 16, color: Colors.white),
                label: Text('대기 기록 업로드 (${c.pendingSyncCount}건)'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiPolicyCard() {
    final model = widget.controller.settings.ollamaModel;
    final ollamaReady = widget.controller.ollamaStatus.isReady;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  '로컬 AI & 할루시네이션 차단 정책',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                ),
              ),
              _miniPill(
                ollamaReady ? '로컬 AI 준비 완료' : '설치·실행 필요',
                ollamaReady ? AppTheme.success : AppTheme.warningDark,
                ollamaReady ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                ollamaReady ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!ollamaReady) ...[
            OllamaSetupCard(controller: widget.controller, compact: true),
            const SizedBox(height: 10),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppTheme.hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ollama $model · keep_alive=0',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          '문제 생성 직후 VRAM을 즉시 반환하여 게임·작업 성능 저하 방지',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _keepAliveZero,
                    activeTrackColor: AppTheme.success,
                    onChanged: (v) => setState(() => _keepAliveZero = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OllamaGpuRecommenderSection(controller: widget.controller),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '최소 3개 독립 출처 일치 강제 (위키피디아·위키데이터 통합 1곳 취급)',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '신뢰 출처 부족 또는 불일치 후보는 DB 저장 없이 자동 폐기',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _enforceThreeSources,
                  activeTrackColor: AppTheme.success,
                  onChanged: (v) => setState(() => _enforceThreeSources = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('test_ja_tts_button'),
                onPressed: () async {
                  final ok = await widget.controller.tts.speak('切り抜き', lang: 'ja-JP', rate: 1.0);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? '일본어 뉴럴 음성(切り抜き) 재생 중입니다.'
                            : '일본어(ja-JP) 음성을 재생할 수 없습니다. 인터넷 연결을 확인하세요.',
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                ),
                icon: const Icon(Icons.volume_up_rounded, size: 15),
                label: const Text('🔊 일본어 음성 테스트 (切り抜き)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              OutlinedButton.icon(
                key: const Key('test_en_tts_button'),
                onPressed: () async {
                  final ok = await widget.controller.tts.speak('Could you drop the repro steps?', lang: 'en-US', rate: 1.0);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? '영어 뉴럴 음성 테스트 재생 중입니다.'
                            : '영어(en-US) 음성을 재생할 수 없습니다. 인터넷 연결을 확인하세요.',
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                ),
                icon: const Icon(Icons.volume_up_rounded, size: 15),
                label: const Text('🔊 영어 음성 테스트', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              OutlinedButton.icon(
                key: const Key('test_stt_mic_button'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('3초간 마이크(STT) 테스트를 시작합니다. 말씀해 보세요!')),
                  );
                  final started = await widget.controller.stt.startListening(
                    localeId: 'en-US',
                    onResult: (_, _) {},
                  );
                  if (!mounted) return;
                  if (!started) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(widget.controller.stt.lastError ?? '마이크를 열 수 없습니다.'),
                      ),
                    );
                    return;
                  }
                  await Future<void>.delayed(const Duration(seconds: 3));
                  final stopRes = await widget.controller.stt.stopListening();
                  if (!mounted) return;
                  final text = stopRes?.transcript ?? '';
                  final level = ((stopRes?.micLevel ?? 0.0) * 100).toStringAsFixed(0);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        text.isNotEmpty
                            ? 'STT 인식 성공: "$text" (피크 레벨 $level%)'
                            : '음성이 감지되지 않았습니다. (피크 레벨 $level%)',
                      ),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                ),
                icon: const Icon(Icons.mic_rounded, size: 15),
                label: const Text('마이크(STT) 인식 테스트', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniPill(String text, Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _EscalationBox extends StatelessWidget {
  final String level;
  final String value;
  final Color bg;
  final Color border;
  final Color levelColor;

  const _EscalationBox({
    required this.level,
    required this.value,
    required this.bg,
    required this.border,
    required this.levelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Text(level, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: levelColor)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
        ],
      ),
    );
  }
}
