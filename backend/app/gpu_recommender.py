from __future__ import annotations

import ctypes
import os
import subprocess
import time
from typing import Any, Optional

_CACHE_TTL_SEC = 60.0
_gpu_cache: dict[str, Any] = {"timestamp": 0.0, "data": None}

_STANDARD_VRAM_GBS = (4, 6, 8, 10, 12, 16, 20, 24, 32, 48)
_STANDARD_RAM_GBS = (4, 6, 8, 12, 16, 24, 32, 48, 64, 96, 128)

_VIRTUAL_KEYWORDS = (
    "microsoft basic",
    "parsec",
    "virtual",
    "remote",
    "citrix",
    "vmware",
    "hyper-v",
)

_DISCRETE_KEYWORDS = (
    "nvidia",
    "geforce",
    "rtx",
    "gtx",
    "quadro",
    "radeon rx",
    "intel(r) arc",
    "intel arc",
)

_IGPU_KEYWORDS = (
    "intel(r) uhd",
    "intel uhd",
    "iris",
    "hd graphics",
    "amd radeon(tm) graphics",
    "vega",
)


def _snap_gb(mb: int, standards: tuple[int, ...]) -> str:
    if mb <= 0:
        return "0 GB"
    gb = mb / 1024.0
    for std in standards:
        if abs(gb - std) / std <= 0.06:
            return f"{std} GB"
    if gb >= 1.0:
        rounded = round(gb)
        if abs(gb - rounded) <= 0.12:
            return f"{rounded} GB"
        return f"{gb:.1f} GB"
    return f"{mb} MB"


def _detect_vendor(name: str) -> str:
    low = (name or "").lower()
    if "nvidia" in low or "geforce" in low or "rtx" in low or "gtx" in low or "quadro" in low:
        return "NVIDIA"
    if "amd" in low or "radeon" in low:
        return "AMD"
    if "intel" in low:
        return "Intel"
    return "Unknown"


def is_virtual_adapter(name: str) -> bool:
    low = (name or "").lower()
    return any(k in low for k in _VIRTUAL_KEYWORDS)


def is_discrete_adapter(name: str, vram_mb: int = 0) -> bool:
    low = (name or "").lower()
    if is_virtual_adapter(low):
        return False
    if any(k in low for k in _DISCRETE_KEYWORDS):
        return True
    if any(k in low for k in _IGPU_KEYWORDS):
        return False
    return vram_mb >= 3500


def _get_system_ram_mb() -> int:
    if os.name == "nt":
        try:
            class _MEMORYSTATUSEX(ctypes.Structure):
                _fields_ = [
                    ("dwLength", ctypes.c_ulong),
                    ("dwMemoryLoad", ctypes.c_ulong),
                    ("ullTotalPhys", ctypes.c_ulonglong),
                    ("ullAvailPhys", ctypes.c_ulonglong),
                    ("ullTotalPageFile", ctypes.c_ulonglong),
                    ("ullAvailPageFile", ctypes.c_ulonglong),
                    ("ullTotalVirtual", ctypes.c_ulonglong),
                    ("ullAvailVirtual", ctypes.c_ulonglong),
                    ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
                ]

            stat = _MEMORYSTATUSEX()
            stat.dwLength = ctypes.sizeof(_MEMORYSTATUSEX)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(stat)):
                return int(stat.ullTotalPhys // (1024 * 1024))
        except Exception:
            pass
    try:
        if hasattr(os, "sysconf"):
            pages = os.sysconf("SC_PHYS_PAGES")
            page_size = os.sysconf("SC_PAGE_SIZE")
            return int((pages * page_size) // (1024 * 1024))
    except Exception:
        pass
    return 0


def _probe_nvidia_smi() -> Optional[dict[str, Any]]:
    try:
        creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        proc = subprocess.run(
            [
                "nvidia-smi",
                "--query-gpu=name,memory.total,memory.free",
                "--format=csv,noheader,nounits",
            ],
            capture_output=True,
            text=True,
            timeout=2.0,
            creationflags=creationflags,
        )
        if proc.returncode != 0 or not proc.stdout.strip():
            return None

        best: Optional[dict[str, Any]] = None
        for line in proc.stdout.strip().splitlines():
            parts = [p.strip() for p in line.split(",")]
            if len(parts) < 2:
                continue
            name = parts[0]
            try:
                total_mb = int(float(parts[1]))
            except ValueError:
                continue
            if is_virtual_adapter(name):
                continue
            candidate = {
                "gpu_name": name,
                "vendor": "NVIDIA",
                "vram_mb": total_mb,
                "is_discrete": True,
                "detection_source": "nvidia-smi",
            }
            if best is None or candidate["vram_mb"] > best["vram_mb"]:
                best = candidate
        return best
    except Exception:
        return None


def _parse_registry_memory_bytes(raw_value: Any) -> int:
    if isinstance(raw_value, int):
        return raw_value if raw_value >= 0 else raw_value & 0xFFFFFFFF
    if isinstance(raw_value, (bytes, bytearray)):
        if len(raw_value) >= 8:
            return int.from_bytes(raw_value[:8], byteorder="little", signed=False)
        if len(raw_value) >= 4:
            return int.from_bytes(raw_value[:4], byteorder="little", signed=False)
    return 0


def pick_best_adapter(adapters: list[dict[str, Any]]) -> Optional[dict[str, Any]]:
    """Filter out virtual drivers and prefer discrete GPUs with highest VRAM."""
    filtered = [a for a in adapters if a.get("gpu_name") and not is_virtual_adapter(str(a["gpu_name"]))]
    if not filtered:
        return None
    for a in filtered:
        a["is_discrete"] = bool(is_discrete_adapter(str(a["gpu_name"]), int(a.get("vram_mb") or 0)))
    filtered.sort(key=lambda a: (1 if a["is_discrete"] else 0, int(a.get("vram_mb") or 0)), reverse=True)
    return filtered[0]


def _probe_windows_registry() -> Optional[dict[str, Any]]:
    if os.name != "nt":
        return None
    try:
        import winreg

        class_path = r"SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}"
        adapters: list[dict[str, Any]] = []
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, class_path) as root:
            idx = 0
            while True:
                try:
                    sub_name = winreg.EnumKey(root, idx)
                    idx += 1
                except OSError:
                    break
                if not sub_name.startswith("0"):
                    continue
                try:
                    with winreg.OpenKey(root, sub_name) as sub:
                        try:
                            driver_desc, _ = winreg.QueryValueEx(sub, "DriverDesc")
                        except OSError:
                            continue
                        name = str(driver_desc or "").strip()
                        if not name or is_virtual_adapter(name):
                            continue
                        mem_bytes = 0
                        for val_name in ("HardwareInformation.qwMemorySize", "HardwareInformation.MemorySize"):
                            try:
                                raw_val, _ = winreg.QueryValueEx(sub, val_name)
                                parsed = _parse_registry_memory_bytes(raw_val)
                                if parsed > mem_bytes:
                                    mem_bytes = parsed
                            except OSError:
                                pass
                        vram_mb = int(mem_bytes // (1024 * 1024)) if mem_bytes > 0 else 0
                        adapters.append(
                            {
                                "gpu_name": name,
                                "vendor": _detect_vendor(name),
                                "vram_mb": vram_mb,
                                "detection_source": "registry",
                            }
                        )
                except OSError:
                    continue
        return pick_best_adapter(adapters)
    except Exception:
        return None


def classify_hardware_tier(vram_mb: int, is_discrete: bool, system_ram_mb: int) -> tuple[str, str]:
    if is_discrete and vram_mb >= 22500:
        return "vram_24gb_plus", "24GB+ 외장 GPU · 대형 모델 풀오프로드 가능"
    if is_discrete and 15300 <= vram_mb < 22500:
        return "vram_16gb", "16GB 외장 GPU · 14B 모델 쾌적 실행"
    if is_discrete and 11500 <= vram_mb < 15300:
        return "vram_12gb", "12GB 외장 GPU · 12B 모델 쾌적 실행"
    if is_discrete and 7600 <= vram_mb < 11500:
        return "vram_8gb", "8GB 외장 GPU · 8B / Gemma 4 E4B 쾌적 실행"
    if is_discrete and 5700 <= vram_mb < 7600:
        return "vram_6gb", "6GB 외장 GPU · 4B~8B 모델 적합"
    if is_discrete and 3500 <= vram_mb < 5700:
        return "vram_4gb", "4GB 외장 GPU · 4B 경량/표준 모델 적합"
    if (not is_discrete or vram_mb < 3500) and system_ram_mb >= 14500:
        return "igpu_16gb_ram", "내장 GPU + 16GB+ RAM · CPU/RAM 경량 모델 권장"
    return "igpu_low_ram", "내장 GPU / 저사양 환경 · 초경량 모델 권장"


_TIER_CATALOG: dict[str, list[dict[str, Any]]] = {
    "vram_24gb_plus": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "gemma4:26b",
            "display_name": "Gemma 4 26B",
            "size_gb": 17.0,
            "min_vram_gb": 20,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "24GB+ VRAM에서 최고 수준의 다국어·추론 문제 생성 품질을 제공합니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:32b",
            "display_name": "Qwen 3 32B",
            "size_gb": 20.0,
            "min_vram_gb": 24,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "CS·물리학·일본어 심화 추론과 정교한 JSON 생성에 강합니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 8,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "빠른 배치 생성이 필요할 때 가볍게 사용할 수 있습니다.",
        },
    ],
    "vram_16gb": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:14b",
            "display_name": "Qwen 3 14B",
            "size_gb": 9.3,
            "min_vram_gb": 12,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "16GB VRAM에 여유 있게 올라가며 속도와 품질의 균형이 뛰어납니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "gemma4:26b",
            "display_name": "Gemma 4 26B",
            "size_gb": 17.0,
            "min_vram_gb": 16,
            "fit_type": "hybrid_ram",
            "fit_label": "GPU+RAM 하이브리드",
            "summary": "일부 레이어를 시스템 RAM에 분담해 고품질 생성이 가능합니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 8,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "초고속 문제 생성용 경량 모델입니다.",
        },
    ],
    "vram_12gb": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "gemma3:12b",
            "display_name": "Gemma 3 12B",
            "size_gb": 8.1,
            "min_vram_gb": 10,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "12GB VRAM에 안정적으로 적재되며 한국어·일본어 표현력이 우수합니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:14b",
            "display_name": "Qwen 3 14B",
            "size_gb": 9.3,
            "min_vram_gb": 12,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "CS·물리학 추론과 정형 JSON 출력 정확도가 높습니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 8,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "빠른 응답과 낮은 전력 소모가 장점입니다.",
        },
    ],
    "vram_8gb": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 6,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "8GB VRAM의 최적 밸런스 모델로 한국어/일본어/CS 생성 품질이 우수합니다.",
        },
        {
            "tier": "recommended_alt",
            "tier_label": "권장 (Gemma 4)",
            "model": "gemma4:e4b",
            "display_name": "Gemma 4 E4B",
            "size_gb": 6.6,
            "min_vram_gb": 8,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "Gemma 4 기반 기본 모델로 자연스러운 다국어 퀴즈 생성에 적합합니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:14b",
            "display_name": "Qwen 3 14B",
            "size_gb": 9.3,
            "min_vram_gb": 12,
            "fit_type": "hybrid_ram",
            "fit_label": "GPU+RAM 하이브리드",
            "summary": "속도는 다소 느려지지만 시스템 RAM과 분담해 높은 품질을 얻을 수 있습니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:4b",
            "display_name": "Qwen 3 4B",
            "size_gb": 2.5,
            "min_vram_gb": 4,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "배터리·발열 부담 없이 매우 빠르게 문제를 생성합니다.",
        },
    ],
    "vram_6gb": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:4b",
            "display_name": "Qwen 3 4B",
            "size_gb": 2.5,
            "min_vram_gb": 4,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "6GB VRAM에서 가장 쾌적하고 안정적으로 실행되는 권장 모델입니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 6,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "VRAM을 알차게 활용해 한층 정교한 문제 생성이 가능합니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:1.7b",
            "display_name": "Qwen 3 1.7B",
            "size_gb": 1.4,
            "min_vram_gb": 2,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "초저지연 생성용 경량 모델입니다.",
        },
    ],
    "vram_4gb": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:4b",
            "display_name": "Qwen 3 4B",
            "size_gb": 2.5,
            "min_vram_gb": 4,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "4GB VRAM에 딱 맞는 권장 모델로 속도와 품질이 균형 잡혀 있습니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 6,
            "fit_type": "hybrid_ram",
            "fit_label": "GPU+RAM 하이브리드",
            "summary": "시스템 RAM 분담을 통해 더 높은 품질을 시도할 수 있습니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:1.7b",
            "display_name": "Qwen 3 1.7B",
            "size_gb": 1.4,
            "min_vram_gb": 2,
            "fit_type": "gpu_full",
            "fit_label": "GPU 전체 적재",
            "summary": "메모리 여유를 크게 남기며 빠르게 실행됩니다.",
        },
    ],
    "igpu_16gb_ram": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:4b",
            "display_name": "Qwen 3 4B",
            "size_gb": 2.5,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "16GB 이상 RAM 환경에서 CPU 추론으로도 실용적인 속도를 냅니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:8b",
            "display_name": "Qwen 3 8B",
            "size_gb": 5.2,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "생성 시간은 길지만 더 높은 문제 품질이 필요할 때 선택하세요.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "qwen3:1.7b",
            "display_name": "Qwen 3 1.7B",
            "size_gb": 1.4,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "내장 GPU 환경에서 가장 가볍고 빠르게 동작합니다.",
        },
    ],
    "igpu_low_ram": [
        {
            "tier": "recommended",
            "tier_label": "권장",
            "model": "qwen3:1.7b",
            "display_name": "Qwen 3 1.7B",
            "size_gb": 1.4,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "저사양 메모리 환경에서 안정적으로 동작하는 초경량 권장 모델입니다.",
        },
        {
            "tier": "high_quality",
            "tier_label": "우수",
            "model": "qwen3:4b",
            "display_name": "Qwen 3 4B",
            "size_gb": 2.5,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "여유 메모리가 있을 때 더 나은 품질을 기대할 수 있습니다.",
        },
        {
            "tier": "light",
            "tier_label": "경량",
            "model": "gemma3:1b",
            "display_name": "Gemma 3 1B",
            "size_gb": 0.8,
            "min_vram_gb": 0,
            "fit_type": "cpu_ram",
            "fit_label": "CPU/RAM 실행",
            "summary": "최소 메모리(0.8GB)로 어디서나 실행 가능한 초경량 모델입니다.",
        },
    ],
}


def detect_gpu_hardware(force_refresh: bool = False) -> dict[str, Any]:
    now = time.monotonic()
    if (
        not force_refresh
        and _gpu_cache["data"] is not None
        and (now - float(_gpu_cache["timestamp"])) < _CACHE_TTL_SEC
    ):
        return dict(_gpu_cache["data"])

    system_ram_mb = _get_system_ram_mb()
    probe = _probe_nvidia_smi() or _probe_windows_registry()

    if probe is not None:
        gpu_name = str(probe["gpu_name"])
        vendor = str(probe.get("vendor") or _detect_vendor(gpu_name))
        vram_mb = int(probe.get("vram_mb") or 0)
        is_discrete = bool(probe.get("is_discrete", is_discrete_adapter(gpu_name, vram_mb)))
        detection_source = str(probe.get("detection_source") or "unknown")
        detected = True
    else:
        gpu_name = "CPU / 내장 그래픽"
        vendor = "Unknown"
        vram_mb = 0
        is_discrete = False
        detection_source = "fallback"
        detected = False

    tier_id, tier_summary = classify_hardware_tier(vram_mb, is_discrete, system_ram_mb)
    data = {
        "detected": detected,
        "gpu_name": gpu_name,
        "vendor": vendor,
        "vram_mb": vram_mb,
        "vram_display_gb": _snap_gb(vram_mb, _STANDARD_VRAM_GBS),
        "is_discrete": is_discrete,
        "system_ram_mb": system_ram_mb,
        "system_ram_display_gb": _snap_gb(system_ram_mb, _STANDARD_RAM_GBS),
        "tier_id": tier_id,
        "tier_summary": tier_summary,
        "detection_source": detection_source,
    }
    _gpu_cache["timestamp"] = now
    _gpu_cache["data"] = dict(data)
    return data


def _norm_model_name(name: str) -> str:
    n = (name or "").strip().lower()
    return n[:-7] if n.endswith(":latest") else n


def build_model_recommendations(
    gpu_info: dict[str, Any],
    installed_models: list[str],
    active_model: str,
) -> list[dict[str, Any]]:
    tier_id = str(gpu_info.get("tier_id") or "igpu_low_ram")
    templates = _TIER_CATALOG.get(tier_id, _TIER_CATALOG["igpu_low_ram"])
    installed_norm = {_norm_model_name(m) for m in (installed_models or [])}
    active_norm = _norm_model_name(active_model)

    result: list[dict[str, Any]] = []
    for item in templates:
        m_norm = _norm_model_name(item["model"])
        entry = dict(item)
        entry["is_installed"] = m_norm in installed_norm
        entry["is_active"] = m_norm == active_norm
        result.append(entry)
    return result
