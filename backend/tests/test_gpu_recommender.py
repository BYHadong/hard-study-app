from __future__ import annotations

from app.gpu_recommender import (
    _parse_registry_memory_bytes,
    _snap_gb,
    _STANDARD_VRAM_GBS,
    build_model_recommendations,
    classify_hardware_tier,
    pick_best_adapter,
)
from app.llm import _extract_json_array, _strip_thinking_blocks


def test_classify_all_8_tiers():
    cases = [
        (24576, True, 32768, "vram_24gb_plus", "gemma4:26b"),
        (16384, True, 32768, "vram_16gb", "qwen3:14b"),
        (12288, True, 32768, "vram_12gb", "gemma3:12b"),
        (8188, True, 32768, "vram_8gb", "qwen3:8b"),
        (6144, True, 16384, "vram_6gb", "qwen3:4b"),
        (4096, True, 16384, "vram_4gb", "qwen3:4b"),
        (0, False, 16384, "igpu_16gb_ram", "qwen3:4b"),
        (0, False, 8192, "igpu_low_ram", "qwen3:1.7b"),
    ]
    for vram_mb, is_disc, ram_mb, expected_tier, expected_first_model in cases:
        tier_id, summary = classify_hardware_tier(vram_mb, is_disc, ram_mb)
        assert tier_id == expected_tier
        assert summary
        recs = build_model_recommendations(
            {"tier_id": tier_id},
            installed_models=["gemma4:e4b"],
            active_model="gemma4:e4b",
        )
        assert len(recs) >= 3
        assert recs[0]["model"] == expected_first_model


def test_vram_snap_and_rtx4060_laptop_recommendations():
    assert _snap_gb(8188, _STANDARD_VRAM_GBS) == "8 GB"
    assert _snap_gb(12288, _STANDARD_VRAM_GBS) == "12 GB"
    assert _snap_gb(16376, _STANDARD_VRAM_GBS) == "16 GB"
    recs = build_model_recommendations(
        {"tier_id": "vram_8gb"},
        installed_models=["gemma4:e4b"],
        active_model="gemma4:e4b",
    )
    models = [r["model"] for r in recs]
    assert "qwen3:8b" in models
    assert "gemma4:e4b" in models
    assert "qwen3:14b" in models
    assert "qwen3:4b" in models
    gemma = next(r for r in recs if r["model"] == "gemma4:e4b")
    assert gemma["is_installed"] is True
    assert gemma["is_active"] is True


def test_virtual_filter_discrete_priority_and_qword_bytes():
    adapters = [
        {"gpu_name": "Microsoft Basic Display Adapter", "vram_mb": 16384},
        {"gpu_name": "Parsec Virtual Display Adapter", "vram_mb": 16384},
        {"gpu_name": "Intel(R) UHD Graphics", "vram_mb": 2048},
        {"gpu_name": "NVIDIA GeForce RTX 4060 Laptop GPU", "vram_mb": 8188},
    ]
    best = pick_best_adapter(adapters)
    assert best is not None
    assert "RTX 4060" in best["gpu_name"]
    assert best["is_discrete"] is True

    # 8 GB as 8-byte little-endian QWORD
    raw_8gb = (8188 * 1024 * 1024).to_bytes(8, byteorder="little", signed=False)
    assert _parse_registry_memory_bytes(raw_8gb) == 8188 * 1024 * 1024


def test_strip_thinking_blocks_and_dict_wrappers():
    sample = '<think>Let me reason about Deadlock...</think>\n```json\n{"concepts": [{"query_en": "Deadlock"}]}\n```'
    assert "<think>" not in _strip_thinking_blocks(sample)
    items = _extract_json_array(sample)
    assert len(items) == 1
    assert items[0]["query_en"] == "Deadlock"

    unclosed = '<think>Analyzing step 1...\n[{"query_en": "TLB"}]'
    items2 = _extract_json_array(unclosed)
    assert len(items2) == 1
    assert items2[0]["query_en"] == "TLB"
