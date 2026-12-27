import 'dart:convert';
import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/presets.dart';

class GpuModelRecommender {
  static GpuHardwareInfo? _cachedGpu;
  static DateTime? _cachedAt;
  static const Duration _cacheTtl = Duration(seconds: 60);

  static String snapVramDisplayGb(int vramMb) {
    if (vramMb <= 0) return '0 GB';
    final gb = vramMb / 1024.0;
    const targets = [4, 6, 8, 10, 12, 16, 20, 24, 32, 48];
    for (final t in targets) {
      if ((gb - t).abs() / t <= 0.06) {
        return '$t GB';
      }
    }
    return '${gb.round()} GB';
  }

  static String detectVendor(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('nvidia') || lower.contains('geforce') || lower.contains('rtx') || lower.contains('gtx')) {
      return 'NVIDIA';
    }
    if (lower.contains('amd') || lower.contains('radeon')) {
      return 'AMD';
    }
    if (lower.contains('intel') || lower.contains('arc') || lower.contains('uhd') || lower.contains('iris')) {
      return 'Intel';
    }
    return 'Unknown';
  }

  static bool isVirtualAdapter(String name) {
    final lower = name.toLowerCase();
    const virtualTokens = [
      'microsoft basic',
      'parsec',
      'virtual',
      'remote',
      'citrix',
      'vmware',
      'hyper-v',
      'indirect display',
      'mirror driver',
    ];
    for (final token in virtualTokens) {
      if (lower.contains(token)) return true;
    }
    return false;
  }

  static bool isDiscreteGpuName(String name) {
    final lower = name.toLowerCase();
    if (isVirtualAdapter(lower)) return false;
    if (lower.contains('nvidia') || lower.contains('geforce') || lower.contains('rtx') || lower.contains('gtx')) {
      return true;
    }
    if (lower.contains('radeon rx') || lower.contains('radeon pro') || lower.contains('intel(r) arc')) {
      return true;
    }
    if (lower.contains('uhd') || lower.contains('iris') || lower.contains('radeon(tm) graphics')) {
      return false;
    }
    return false;
  }

  /// Classifies hardware into one of 8 tiers returning `(tierId, tierSummary)`.
  static (String tierId, String tierSummary) classifyHardwareTier({
    required int vramMb,
    required bool isDiscrete,
    required int systemRamMb,
  }) {
    if (isDiscrete && vramMb >= 22500) {
      return ('vram_24gb_plus', '고성능 24GB+ VRAM — 대형 모델 풀 GPU 가속 최적화');
    }
    if (isDiscrete && vramMb >= 15300) {
      return ('vram_16gb', '16GB VRAM — 14B 풀 GPU & 26B 하이브리드 구동 가능');
    }
    if (isDiscrete && vramMb >= 11500) {
      return ('vram_12gb', '12GB VRAM — 12B~14B 풀 GPU 쾌적 구동');
    }
    if (isDiscrete && vramMb >= 7600) {
      return ('vram_8gb', '8GB VRAM — Qwen3 8B / Gemma 4 E4B 풀 GPU 최적화');
    }
    if (isDiscrete && vramMb >= 5700) {
      return ('vram_6gb', '6GB VRAM — 4B~8B GPU 쾌적 구동');
    }
    if (isDiscrete && vramMb >= 3500) {
      return ('vram_4gb', '4GB VRAM — 4B 풀 GPU · 8B 하이브리드 권장');
    }
    if (systemRamMb >= 14500) {
      return ('igpu_16gb_ram', '내장 그래픽 + 16GB+ RAM — CPU/RAM 경량 모델 권장');
    }
    return ('igpu_low_ram', '내장 그래픽 · 저용량 RAM — 초경량 1.7B/1B 모델 권장');
  }

  static String _fitLabel(String fitType) {
    switch (fitType) {
      case 'gpu_full':
        return 'GPU 100% 풀 가속';
      case 'hybrid_ram':
        return 'GPU + RAM 하이브리드';
      case 'cpu_ram':
      default:
        return 'CPU + RAM 구동';
    }
  }

  static List<OllamaModelRecommendation> _templatesForTier(String tierId) {
    OllamaModelRecommendation r({
      required String tier,
      required String tierLabel,
      required String model,
      required String displayName,
      required double sizeGb,
      required int minVramGb,
      required String fitType,
      required String summary,
    }) =>
        OllamaModelRecommendation(
          tier: tier,
          tierLabel: tierLabel,
          model: model,
          displayName: displayName,
          sizeGb: sizeGb,
          minVramGb: minVramGb,
          fitType: fitType,
          fitLabel: _fitLabel(fitType),
          summary: summary,
        );

    switch (tierId) {
      case 'vram_24gb_plus':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'gemma4:26b',
            displayName: 'Gemma 4 26B',
            sizeGb: 17.0,
            minVramGb: 20,
            fitType: 'gpu_full',
            summary: '최신 추론·다국어 균형 최강, 24GB+ VRAM에 여유롭게 상주',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:32b',
            displayName: 'Qwen 3 32B',
            sizeGb: 20.0,
            minVramGb: 24,
            fitType: 'gpu_full',
            summary: 'CS·물리 고난도 문제 생성 및 정밀 검증 품질 최상위',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'gpu_full',
            summary: '즉각적인 생성 속도와 낮은 전력 소모가 필요할 때 추천',
          ),
        ];
      case 'vram_16gb':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:14b',
            displayName: 'Qwen 3 14B',
            sizeGb: 9.3,
            minVramGb: 12,
            fitType: 'gpu_full',
            summary: '16GB VRAM에서 풀 GPU 속도로 뛰어난 한·일·영/전공 생성 품질',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'gemma4:26b',
            displayName: 'Gemma 4 26B',
            sizeGb: 17.0,
            minVramGb: 20,
            fitType: 'hybrid_ram',
            summary: '시스템 RAM 오프로드로 상위 추론 품질을 경험할 때 선택',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'gpu_full',
            summary: '빠른 배치 생성과 여유로운 VRAM 마진 확보',
          ),
        ];
      case 'vram_12gb':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'gemma3:12b',
            displayName: 'Gemma 3 12B',
            sizeGb: 8.1,
            minVramGb: 10,
            fitType: 'gpu_full',
            summary: '12GB VRAM에 완벽히 맞는 균형형 다국어·전공 모델',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:14b',
            displayName: 'Qwen 3 14B',
            sizeGb: 9.3,
            minVramGb: 12,
            fitType: 'gpu_full',
            summary: '추론·코드·수학 문제 품질이 가장 높은 12GB 상위 선택',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'gpu_full',
            summary: '고속 생성 및 게임 병행 시 가벼운 메모리 점유',
          ),
        ];
      case 'vram_8gb':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'gpu_full',
            summary: '8GB VRAM 최고 균형! 한·일·영/CS·물리 모두 풀 GPU 쾌적 생성',
          ),
          r(
            tier: 'recommended',
            tierLabel: '권장 (Gemma 4)',
            model: 'gemma4:e4b',
            displayName: 'Gemma 4 E4B',
            sizeGb: 6.6,
            minVramGb: 8,
            fitType: 'gpu_full',
            summary: 'Hard Study 기본 권장 모델 · 자연스러운 설명과 3출처 검증 궁합 최적',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:14b',
            displayName: 'Qwen 3 14B',
            sizeGb: 9.3,
            minVramGb: 12,
            fitType: 'hybrid_ram',
            summary: '일부 레이어를 시스템 RAM으로 분산해 상위 품질 확보 (다소 느림)',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:4b',
            displayName: 'Qwen 3 4B',
            sizeGb: 2.5,
            minVramGb: 4,
            fitType: 'gpu_full',
            summary: '초고속 생성·저발열이 필요할 때 적합한 경량 모델',
          ),
        ];
      case 'vram_6gb':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:4b',
            displayName: 'Qwen 3 4B',
            sizeGb: 2.5,
            minVramGb: 4,
            fitType: 'gpu_full',
            summary: '6GB VRAM에서 여유롭게 초고속 구동되는 추천 모델',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'gpu_full',
            summary: 'VRAM을 꽉 채워 더 높은 전공·언어 문제 품질 제공',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:1.7b',
            displayName: 'Qwen 3 1.7B',
            sizeGb: 1.4,
            minVramGb: 2,
            fitType: 'gpu_full',
            summary: '극히 낮은 메모리 사용량으로 즉각적인 응답 확보',
          ),
        ];
      case 'vram_4gb':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:4b',
            displayName: 'Qwen 3 4B',
            sizeGb: 2.5,
            minVramGb: 4,
            fitType: 'gpu_full',
            summary: '4GB VRAM에 최적화 — 안정적인 속도와 양호한 한국어 품질',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'hybrid_ram',
            summary: 'GPU+RAM 하이브리드로 품질을 높이는 상위 옵션',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:1.7b',
            displayName: 'Qwen 3 1.7B',
            sizeGb: 1.4,
            minVramGb: 2,
            fitType: 'gpu_full',
            summary: '저사양 노트북에서도 부담 없이 빠르게 실행',
          ),
        ];
      case 'igpu_16gb_ram':
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:4b',
            displayName: 'Qwen 3 4B',
            sizeGb: 2.5,
            minVramGb: 4,
            fitType: 'cpu_ram',
            summary: '16GB+ 시스템 RAM에서 CPU로 가장 실용적인 속도와 품질 균형',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:8b',
            displayName: 'Qwen 3 8B',
            sizeGb: 5.2,
            minVramGb: 6,
            fitType: 'cpu_ram',
            summary: '속도는 느리지만 내장 그래픽 PC에서 가장 좋은 문제 품질',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'qwen3:1.7b',
            displayName: 'Qwen 3 1.7B',
            sizeGb: 1.4,
            minVramGb: 2,
            fitType: 'cpu_ram',
            summary: '배터리·발열 걱정 없이 빠르게 생성하는 초경량 모델',
          ),
        ];
      case 'igpu_low_ram':
      default:
        return [
          r(
            tier: 'recommended',
            tierLabel: '권장',
            model: 'qwen3:1.7b',
            displayName: 'Qwen 3 1.7B',
            sizeGb: 1.4,
            minVramGb: 2,
            fitType: 'cpu_ram',
            summary: '저용량 RAM PC에서 안정적으로 동작하는 최우선 추천 모델',
          ),
          r(
            tier: 'best',
            tierLabel: '우수',
            model: 'qwen3:4b',
            displayName: 'Qwen 3 4B',
            sizeGb: 2.5,
            minVramGb: 4,
            fitType: 'cpu_ram',
            summary: '여유 메모리가 있을 때 더 나은 품질로 생성',
          ),
          r(
            tier: 'lightweight',
            tierLabel: '경량',
            model: 'gemma3:1b',
            displayName: 'Gemma 3 1B',
            sizeGb: 0.8,
            minVramGb: 1,
            fitType: 'cpu_ram',
            summary: '최소 800MB 용량의 초소형 모델 — 가장 빠른 CPU 추론',
          ),
        ];
    }
  }

  static List<OllamaModelRecommendation> classifyAndRecommend({
    required GpuHardwareInfo gpu,
    required List<String> installedModels,
    required String activeModel,
  }) {
    final (tierId, _) = classifyHardwareTier(
      vramMb: gpu.vramMb,
      isDiscrete: gpu.isDiscrete,
      systemRamMb: gpu.systemRamMb,
    );
    final activeLower = activeModel.trim().toLowerCase();
    final activeBase = activeLower.split(':').first;

    return _templatesForTier(tierId).map((rec) {
      final installed = OllamaStatus.modelListContains(installedModels, rec.model);
      final recLower = rec.model.toLowerCase();
      final isActive = recLower == activeLower ||
          (!activeLower.contains(':') && recLower.split(':').first == activeBase) ||
          (activeLower.endsWith(':latest') && recLower.split(':').first == activeBase);
      return rec.withInstallState(isInstalled: installed, isActive: isActive);
    }).toList();
  }

  /// Parses CSV output from `nvidia-smi --query-gpu=name,memory.total,memory.free --format=csv,noheader,nounits`.
  static ({String name, int vramMb})? parseNvidiaSmiOutput(String stdout) {
    String? bestName;
    var bestVram = 0;
    for (final rawLine in stdout.split(RegExp(r'[\r\n]+'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(',');
      if (parts.length < 2) continue;
      final name = parts[0].trim();
      final totalStr = parts[1].trim();
      final total = int.tryParse(totalStr) ?? double.tryParse(totalStr)?.round() ?? 0;
      if (name.isNotEmpty && total > bestVram) {
        bestName = name;
        bestVram = total;
      }
    }
    if (bestName == null || bestVram <= 0) return null;
    return (name: bestName, vramMb: bestVram);
  }

  static Future<GpuHardwareInfo> detectWindowsGpuHardware({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh && _cachedGpu != null && _cachedAt != null && now.difference(_cachedAt!) < _cacheTtl) {
      return _cachedGpu!;
    }
    if (kIsWeb || !Platform.isWindows) {
      return const GpuHardwareInfo(
        detected: false,
        gpuName: '모바일/비-Windows 환경',
        vendor: 'Unknown',
        tierId: 'igpu_low_ram',
        tierSummary: 'PC의 Ollama 서버를 통해 GPU를 사용합니다',
        detectionSource: 'unsupported',
      );
    }

    String? gpuName;
    var vramMb = 0;
    var isDiscrete = false;
    var source = 'none';
    var systemRamMb = 0;

    // 1. Try nvidia-smi first (exact 64-bit MiB VRAM, zero 32-bit AdapterRAM cap)
    try {
      final res = await Process.run(
        'nvidia-smi',
        ['--query-gpu=name,memory.total,memory.free', '--format=csv,noheader,nounits'],
        runInShell: false,
      ).timeout(const Duration(seconds: 3));
      if (res.exitCode == 0) {
        final parsed = parseNvidiaSmiOutput(res.stdout.toString());
        if (parsed != null) {
          gpuName = parsed.name;
          vramMb = parsed.vramMb;
          isDiscrete = true;
          source = 'nvidia-smi';
        }
      }
    } catch (_) {}

    // 2. Single PowerShell call for system RAM + fallback 64-bit Display Class Registry GPU probe
    try {
      const psScript = r'''
$ramBytes = 0
try { $ramBytes = (Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).TotalPhysicalMemory } catch {}
$gpus = @()
$regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
Get-ChildItem $regPath -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match '^\d{4}$' } | ForEach-Object {
  $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
  $desc = $p.DriverDesc
  if ($desc) {
    $mem = 0L
    $raw = $p.'HardwareInformation.qwMemorySize'
    if ($raw -is [byte[]] -and $raw.Length -ge 8) {
      $mem = [BitConverter]::ToInt64($raw, 0)
    } elseif ($raw -ne $null) {
      try { $mem = [int64]$raw } catch {}
    }
    if ($mem -le 0) {
      $raw32 = $p.'HardwareInformation.MemorySize'
      if ($raw32 -is [byte[]] -and $raw32.Length -ge 4) {
        $mem = [int64]([BitConverter]::ToUInt32($raw32, 0))
      } elseif ($raw32 -ne $null) {
        try { $mem = [int64]$raw32 } catch {}
      }
    }
    $gpus += @{ name = [string]$desc; vram_mb = [int]([math]::Round($mem / 1MB)) }
  }
}
$out = @{ ram_mb = [int]([math]::Round($ramBytes / 1MB)); gpus = $gpus }
$out | ConvertTo-Json -Compress -Depth 4
''';
      final res = await Process.run(
        'powershell.exe',
        ['-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-Command', psScript],
        runInShell: false,
      ).timeout(const Duration(seconds: 6));
      if (res.exitCode == 0) {
        final rawJson = res.stdout.toString().trim();
        if (rawJson.isNotEmpty) {
          final data = jsonDecode(rawJson) as Map<String, dynamic>;
          systemRamMb = (data['ram_mb'] as num?)?.toInt() ?? 0;

          if (gpuName == null || vramMb <= 0) {
            final rawGpus = data['gpus'];
            final gpuList = rawGpus is List
                ? rawGpus.whereType<Map<String, dynamic>>().toList()
                : (rawGpus is Map<String, dynamic> ? [rawGpus] : <Map<String, dynamic>>[]);

            String? bestName;
            var bestVram = 0;
            var bestDiscrete = false;
            for (final g in gpuList) {
              final name = (g['name'] as String? ?? '').trim();
              final mem = (g['vram_mb'] as num?)?.toInt() ?? 0;
              if (name.isEmpty || isVirtualAdapter(name)) continue;
              final disc = isDiscreteGpuName(name);
              final better = bestName == null ||
                  (disc && !bestDiscrete) ||
                  (disc == bestDiscrete && mem > bestVram);
              if (better) {
                bestName = name;
                bestVram = mem;
                bestDiscrete = disc;
              }
            }
            if (bestName != null) {
              gpuName = bestName;
              vramMb = bestVram;
              isDiscrete = bestDiscrete;
              source = 'windows_registry_64bit';
            }
          }
        }
      }
    } catch (_) {}

    final finalName = gpuName ?? '미감지';
    final (tierId, tierSummary) = classifyHardwareTier(
      vramMb: vramMb,
      isDiscrete: isDiscrete,
      systemRamMb: systemRamMb,
    );

    final info = GpuHardwareInfo(
      detected: gpuName != null,
      gpuName: finalName,
      vendor: detectVendor(finalName),
      vramMb: vramMb,
      vramDisplayGb: snapVramDisplayGb(vramMb),
      isDiscrete: isDiscrete,
      systemRamMb: systemRamMb,
      systemRamDisplayGb: snapVramDisplayGb(systemRamMb),
      tierId: tierId,
      tierSummary: tierSummary,
      detectionSource: source,
    );
    _cachedGpu = info;
    _cachedAt = now;
    return info;
  }
}
