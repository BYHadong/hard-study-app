class GamePreset {
  final String exe;
  final String label;
  final bool defaultOn;

  const GamePreset({
    required this.exe,
    required this.label,
    this.defaultOn = false,
  });
}

class DomainPreset {
  final String domain;
  final String label;
  final bool defaultOn;

  const DomainPreset({
    required this.domain,
    required this.label,
    this.defaultOn = false,
  });
}

class DomainCategory {
  final String title;
  final List<DomainPreset> domains;

  const DomainCategory({
    required this.title,
    required this.domains,
  });
}

const List<GamePreset> kPopularGamePresets = [
  GamePreset(exe: 'fczf.exe', label: 'FC 온라인 (피파 온라인 4)', defaultOn: true),
  GamePreset(exe: 'LeagueClient.exe', label: '리그 오브 레전드 · TFT 클라이언트', defaultOn: true),
  GamePreset(exe: 'League of Legends.exe', label: '리그 오브 레전드 · TFT 인게임', defaultOn: true),
  GamePreset(exe: 'LOSTARK.exe', label: '로스트아크', defaultOn: true),
  GamePreset(exe: 'steam.exe', label: 'Steam 런처 전체 알림', defaultOn: true),
  GamePreset(exe: 'Lethal Company.exe', label: '리썰 컴퍼니', defaultOn: true),
  GamePreset(exe: 'fconline.exe', label: 'FC 온라인 런처'),
  GamePreset(exe: 'VALORANT-Win64-Shipping.exe', label: '발로란트'),
  GamePreset(exe: 'TslGame.exe', label: '배틀그라운드'),
  GamePreset(exe: 'Overwatch.exe', label: '오버워치 2'),
  GamePreset(exe: 'MapleStory.exe', label: '메이플스토리'),
  GamePreset(exe: 'GenshinImpact.exe', label: '원신'),
  GamePreset(exe: 'StarRail.exe', label: '붕괴: 스타레일'),
  GamePreset(exe: 'Stove.exe', label: '스토브 클라이언트'),
];

const List<String> kDefaultWatchedGameExes = [
  'fczf.exe',
  'LeagueClient.exe',
  'League of Legends.exe',
  'LOSTARK.exe',
  'steam.exe',
  'Lethal Company.exe',
];

String? gameDisplayName(String exe) {
  final lower = exe.trim().toLowerCase();
  for (final p in kPopularGamePresets) {
    if (p.exe.toLowerCase() == lower) return p.label;
  }
  return null;
}

const List<DomainCategory> kPopularDomainCategories = [
  DomainCategory(
    title: '영상 · 스트리밍',
    domains: [
      DomainPreset(domain: 'youtube.com', label: 'YouTube', defaultOn: true),
      DomainPreset(domain: 'chzzk.naver.com', label: '치지직', defaultOn: true),
      DomainPreset(domain: 'soop.co.kr', label: 'SOOP', defaultOn: true),
      DomainPreset(domain: 'twitch.tv', label: 'Twitch', defaultOn: true),
    ],
  ),
  DomainCategory(
    title: 'OTT · 애니',
    domains: [
      DomainPreset(domain: 'laftel.net', label: '라프텔', defaultOn: true),
      DomainPreset(domain: 'netflix.com', label: 'Netflix', defaultOn: true),
      DomainPreset(domain: 'tving.com', label: 'TVING', defaultOn: true),
      DomainPreset(domain: 'wavve.com', label: 'wavve', defaultOn: true),
      DomainPreset(domain: 'coupangplay.com', label: '쿠팡플레이', defaultOn: true),
      DomainPreset(domain: 'disneyplus.com', label: 'Disney+', defaultOn: true),
      DomainPreset(domain: 'watcha.com', label: '왓챠', defaultOn: true),
    ],
  ),
  DomainCategory(
    title: '커뮤니티 · SNS',
    domains: [
      DomainPreset(domain: 'kone.gg', label: '코네 (kone.gg)', defaultOn: true),
      DomainPreset(domain: 'arca.live', label: '아카라이브'),
      DomainPreset(domain: 'dcinside.com', label: '디시인사이드'),
      DomainPreset(domain: 'fmkorea.com', label: '에펨코리아'),
      DomainPreset(domain: 'inven.co.kr', label: '인벤'),
      DomainPreset(domain: 'ruliweb.com', label: '루리웹'),
      DomainPreset(domain: 'x.com', label: 'X (트위터)'),
      DomainPreset(domain: 'reddit.com', label: 'Reddit'),
    ],
  ),
];

const List<String> kDefaultBlockedDomains = [
  'youtube.com',
  'laftel.net',
  'netflix.com',
  'tving.com',
  'wavve.com',
  'coupangplay.com',
  'disneyplus.com',
  'watcha.com',
  'chzzk.naver.com',
  'soop.co.kr',
  'twitch.tv',
  'kone.gg',
];

class GpuHardwareInfo {
  final bool detected;
  final String gpuName;
  final String vendor;
  final int vramMb;
  final String vramDisplayGb;
  final bool isDiscrete;
  final int systemRamMb;
  final String systemRamDisplayGb;
  final String tierId;
  final String tierSummary;
  final String detectionSource;

  const GpuHardwareInfo({
    this.detected = false,
    this.gpuName = '미감지',
    this.vendor = 'Unknown',
    this.vramMb = 0,
    this.vramDisplayGb = '0 GB',
    this.isDiscrete = false,
    this.systemRamMb = 0,
    this.systemRamDisplayGb = '0 GB',
    this.tierId = 'igpu_low_ram',
    this.tierSummary = '하드웨어 자동 진단 대기 중',
    this.detectionSource = 'none',
  });

  factory GpuHardwareInfo.fromJson(Map<String, dynamic> json) => GpuHardwareInfo(
        detected: json['detected'] as bool? ?? false,
        gpuName: json['gpu_name'] as String? ?? '미감지',
        vendor: json['vendor'] as String? ?? 'Unknown',
        vramMb: (json['vram_mb'] as num?)?.toInt() ?? 0,
        vramDisplayGb: json['vram_display_gb'] as String? ?? '0 GB',
        isDiscrete: json['is_discrete'] as bool? ?? false,
        systemRamMb: (json['system_ram_mb'] as num?)?.toInt() ?? 0,
        systemRamDisplayGb: json['system_ram_display_gb'] as String? ?? '0 GB',
        tierId: json['tier_id'] as String? ?? 'igpu_low_ram',
        tierSummary: json['tier_summary'] as String? ?? '',
        detectionSource: json['detection_source'] as String? ?? 'none',
      );

  Map<String, dynamic> toJson() => {
        'detected': detected,
        'gpu_name': gpuName,
        'vendor': vendor,
        'vram_mb': vramMb,
        'vram_display_gb': vramDisplayGb,
        'is_discrete': isDiscrete,
        'system_ram_mb': systemRamMb,
        'system_ram_display_gb': systemRamDisplayGb,
        'tier_id': tierId,
        'tier_summary': tierSummary,
        'detection_source': detectionSource,
      };
}

class OllamaModelRecommendation {
  final String tier; // 'recommended' | 'best' | 'lightweight'
  final String tierLabel; // '권장' | '권장 (Gemma 4)' | '우수' | '경량'
  final String model;
  final String displayName;
  final double sizeGb;
  final int minVramGb;
  final String fitType; // 'gpu_full' | 'hybrid_ram' | 'cpu_ram'
  final String fitLabel;
  final String summary;
  final bool isInstalled;
  final bool isActive;

  const OllamaModelRecommendation({
    required this.tier,
    required this.tierLabel,
    required this.model,
    required this.displayName,
    required this.sizeGb,
    required this.minVramGb,
    required this.fitType,
    required this.fitLabel,
    required this.summary,
    this.isInstalled = false,
    this.isActive = false,
  });

  OllamaModelRecommendation withInstallState({
    required bool isInstalled,
    required bool isActive,
  }) =>
      OllamaModelRecommendation(
        tier: tier,
        tierLabel: tierLabel,
        model: model,
        displayName: displayName,
        sizeGb: sizeGb,
        minVramGb: minVramGb,
        fitType: fitType,
        fitLabel: fitLabel,
        summary: summary,
        isInstalled: isInstalled,
        isActive: isActive,
      );

  factory OllamaModelRecommendation.fromJson(Map<String, dynamic> json) =>
      OllamaModelRecommendation(
        tier: json['tier'] as String? ?? 'recommended',
        tierLabel: json['tier_label'] as String? ?? '권장',
        model: json['model'] as String? ?? '',
        displayName: json['display_name'] as String? ?? (json['model'] as String? ?? ''),
        sizeGb: (json['size_gb'] as num?)?.toDouble() ?? 0.0,
        minVramGb: (json['min_vram_gb'] as num?)?.toInt() ?? 0,
        fitType: json['fit_type'] as String? ?? 'gpu_full',
        fitLabel: json['fit_label'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        isInstalled: json['is_installed'] as bool? ?? false,
        isActive: json['is_active'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'tier': tier,
        'tier_label': tierLabel,
        'model': model,
        'display_name': displayName,
        'size_gb': sizeGb,
        'min_vram_gb': minVramGb,
        'fit_type': fitType,
        'fit_label': fitLabel,
        'summary': summary,
        'is_installed': isInstalled,
        'is_active': isActive,
      };
}

class OllamaStatus {
  final bool ollamaInstalled;
  final bool ollamaAvailable;
  final String ollamaModel;
  final List<String> installedModels;
  final bool ollamaModelPulled;
  final GpuHardwareInfo? gpuInfo;
  final List<OllamaModelRecommendation> recommendations;

  const OllamaStatus({
    this.ollamaInstalled = false,
    this.ollamaAvailable = false,
    this.ollamaModel = 'gemma4:e4b',
    this.installedModels = const [],
    this.ollamaModelPulled = false,
    this.gpuInfo,
    this.recommendations = const [],
  });

  bool get isReady => ollamaAvailable && ollamaModelPulled;

  static bool modelListContains(List<String> installed, String target) {
    final t = target.trim().toLowerCase();
    if (t.isEmpty) return false;
    final tBase = t.split(':').first;
    for (final raw in installed) {
      final m = raw.trim().toLowerCase();
      if (m == t) return true;
      if (!t.contains(':') && m.split(':').first == tBase) return true;
      if (t.endsWith(':latest') && m.split(':').first == tBase) return true;
    }
    return false;
  }

  factory OllamaStatus.fromJson(Map<String, dynamic> json) {
    final rawModels = json['installed_models'];
    final models = rawModels is List
        ? rawModels.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>[];
    final model = json['ollama_model'] as String? ?? 'gemma4:e4b';
    final available = json['ollama_available'] as bool? ?? false;
    final pulled = json['ollama_model_pulled'] as bool? ?? modelListContains(models, model);
    final rawGpu = json['gpu_info'];
    final gpuInfo = rawGpu is Map<String, dynamic> ? GpuHardwareInfo.fromJson(rawGpu) : null;
    final rawRecs = json['recommendations'];
    final recs = rawRecs is List
        ? rawRecs
            .whereType<Map<String, dynamic>>()
            .map(OllamaModelRecommendation.fromJson)
            .toList()
        : const <OllamaModelRecommendation>[];

    return OllamaStatus(
      ollamaInstalled: json['ollama_installed'] as bool? ?? available,
      ollamaAvailable: available,
      ollamaModel: model,
      installedModels: models,
      ollamaModelPulled: pulled,
      gpuInfo: gpuInfo,
      recommendations: recs,
    );
  }
}
