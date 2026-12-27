import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';

class SettingsTab extends StatefulWidget {
  final AppController controller;

  const SettingsTab({super.key, required this.controller});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _urlCtrl;
  late final TextEditingController _ssidCtrl;
  late final TextEditingController _domainsCtrl;
  late final TextEditingController _packagesCtrl;
  late final TextEditingController _gamesCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _urlCtrl = TextEditingController(text: widget.controller.api.baseUrl);
    _ssidCtrl = TextEditingController(text: s.homeWifiSsid);
    _domainsCtrl = TextEditingController(text: s.blockedDomains.join(', '));
    _packagesCtrl = TextEditingController(text: s.blockedAndroidPackages.join(', '));
    _gamesCtrl = TextEditingController(text: s.watchedGameExes.join(', '));
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _ssidCtrl.dispose();
    _domainsCtrl.dispose();
    _packagesCtrl.dispose();
    _gamesCtrl.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String input) =>
      input.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  Future<void> _saveUrl() async {
    final ok = await widget.controller.saveBackendUrl(_urlCtrl.text);
    if (!mounted) return;
    final s = widget.controller.settings;
    _ssidCtrl.text = s.homeWifiSsid;
    _domainsCtrl.text = s.blockedDomains.join(', ');
    _packagesCtrl.text = s.blockedAndroidPackages.join(', ');
    _gamesCtrl.text = s.watchedGameExes.join(', ');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '백엔드 연결 성공!' : '연결 실패: 주소와 서버 실행 여부를 확인하세요.')),
    );
  }

  Future<void> _saveSettings() async {
    final updated = AppSettingsModel(
      homeWifiSsid: _ssidCtrl.text.trim(),
      blockedDomains: _splitCsv(_domainsCtrl.text),
      blockedAndroidPackages: _splitCsv(_packagesCtrl.text),
      watchedGameExes: _splitCsv(_gamesCtrl.text),
      unlockMinutes: widget.controller.settings.unlockMinutes,
      ollamaModel: widget.controller.settings.ollamaModel,
      interestTags: widget.controller.settings.interestTags,
    );
    final ok = await widget.controller.saveSettings(updated);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '설정이 서버와 동기화되었습니다.' : '로컬에만 저장되었습니다. (오프라인)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final pad = isWide ? 28.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildServerAndTargets()),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: _buildSyncAndAndroid(context)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildServerAndTargets(),
                        const SizedBox(height: 16),
                        _buildSyncAndAndroid(context),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildServerAndTargets() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('백엔드 서버 주소', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text(
                  'Windows 기본: http://127.0.0.1:8765 · Android LAN: http://192.168.x.x:8765',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(labelText: 'Server URL'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _saveUrl,
                      style: ElevatedButton.styleFrom(minimumSize: const Size(120, 52)),
                      child: const Text('연결 테스트'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('집 Wi-Fi & 차단 대상 설정', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                  controller: _ssidCtrl,
                  decoration: const InputDecoration(
                    labelText: '집 Wi-Fi SSID (home_wifi_ssid)',
                    hintText: '예: MyHome_5G',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _packagesCtrl,
                  decoration: const InputDecoration(
                    labelText: '차단 Android 앱 패키지 (쉼표 구분)',
                    hintText: 'com.google.android.youtube, net.laftel.android',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _domainsCtrl,
                  decoration: const InputDecoration(
                    labelText: '차단 웹 도메인 (쉼표 구분)',
                    hintText: 'youtube.com, laftel.net, chzzk.naver.com',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _gamesCtrl,
                  decoration: const InputDecoration(
                    labelText: '감시 게임 .exe (쉼표 구분)',
                    hintText: 'VALORANT-Win64-Shipping.exe, LeagueClient.exe',
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _saveSettings,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(160, 52)),
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('설정 저장'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('에스컬레이션 규칙 (1차 → 2차 → 3차+)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _stepBox('1차 해제', '1문제', AppTheme.success),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.textSecondary)),
                    _stepBox('2차 연장', '2문제', AppTheme.warning),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.textSecondary)),
                    _stepBox('3차+ 연속', '3문제', AppTheme.danger),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '마지막 해제 만료 후 2시간이 지나면 자동으로 1차(1문제)로 초기화됩니다.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepBox(String stage, String count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            Text(stage, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 2),
            Text(count, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncAndAndroid(BuildContext context) {
    final c = widget.controller;
    final gate = c.gateStatus;
    final kb = (c.packBytes / 1024).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.sync_rounded, color: AppTheme.secondary),
                    SizedBox(width: 8),
                    Text(
                      '초경량 텍스트 문제 팩 동기화 (<1 MB)',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '저장된 문제: ${c.packCount}개 ($kb KB) · 업로드 대기 기록: ${c.pendingSyncCount}건',
                  style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary),
                ),
                if (c.packUpdatedAt != null)
                  Text(
                    '마지막 동기화: ${c.packUpdatedAt!.split('T').first}',
                    style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: c.syncing
                          ? null
                          : () async {
                              final msg = await c.downloadOfflinePack(limit: 150);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                            },
                      style: ElevatedButton.styleFrom(minimumSize: const Size(200, 52)),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('문제 팩 다운로드 (150문제)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: c.syncing
                          ? null
                          : () async {
                              final msg = await c.uploadPendingSync();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                            },
                      style: OutlinedButton.styleFrom(minimumSize: const Size(200, 52)),
                      icon: const Icon(Icons.upload_rounded),
                      label: Text('오프라인 기록 업로드 (${c.pendingSyncCount})'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Android 집 Wi-Fi 앱 게이트', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                if (!gate.supported)
                  const Text(
                    '현재 플랫폼(Windows/테스트)에서는 Android 네이티브 앱 차단 감시가 N/A 입니다. Windows에서는 Chrome 확장 프로그램과 Game Watcher가 동작합니다.',
                    style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
                  )
                else ...[
                  Text('현재 Wi-Fi SSID: ${gate.currentSsid ?? "감지 안 됨 (위치 권한 필요)"}'),
                  const SizedBox(height: 6),
                  Text('사용 기록 접근 권한: ${gate.hasUsageStatsPermission ? "허용됨" : "필요"}'),
                  Text('다른 앱 위에 표시 권한: ${gate.hasOverlayPermission ? "허용됨" : "필요"}'),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      OutlinedButton(
                        onPressed: c.gateBridge.openUsageStatsSettings,
                        style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
                        child: const Text('사용 기록 권한 열기'),
                      ),
                      OutlinedButton(
                        onPressed: c.gateBridge.openOverlaySettings,
                        style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
                        child: const Text('오버레이 권한 열기'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => c.toggleAndroidWatcher(!gate.watcherRunning),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(180, 52)),
                        icon: Icon(gate.watcherRunning ? Icons.stop_rounded : Icons.play_arrow_rounded),
                        label: Text(gate.watcherRunning ? '집 Wi-Fi 감시 중지' : '집 Wi-Fi 감시 시작'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: AppTheme.success),
                    SizedBox(width: 8),
                    Text('로컬 AI & 할루시네이션 차단 정책', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
                SizedBox(height: 10),
                Text(
                  '• 독립 출처 최소 3곳 강제 ON (위키피디아 전 언어판 통합 1곳 취급)\n• Ollama 로컬 생성 직후 keep_alive=0 으로 GPU VRAM 즉시 반환\n• 근거 부족/불일치 문항은 DB 저장 전 자동 폐기',
                  style: TextStyle(fontSize: 13.5, height: 1.55, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
