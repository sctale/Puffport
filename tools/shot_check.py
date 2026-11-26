#!/usr/bin/env python3
"""校验固定 UI 截图：尺寸、文件体积与画面方差，防止交付空截图。"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs" / "shots"
EXPECTED = ["home", "prep", "run", "combat", "range", "bag", "result", "fail", "chase", "collection", "info", "pause", "return", "atrium", "tower"]


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass
    errors: list[str] = []
    checked: list[str] = []
    for name in EXPECTED:
        path = SHOTS / f"ui_{name}.png"
        if not path.is_file():
            errors.append(f"missing shot {path.name}")
            continue
        try:
            with Image.open(path) as image:
                image.load()
                if image.size != (1280, 720):
                    errors.append(f"{path.name}: size {image.size} != (1280, 720)")
                rgb = image.convert("RGB")
                stat = ImageStat.Stat(rgb)
                variance = sum(stat.var) / 3.0
                colors = len(rgb.resize((160, 90)).getcolors(maxcolors=160 * 90) or [])
                if path.stat().st_size < 18_000:
                    errors.append(f"{path.name}: file too small")
                if variance < 80.0:
                    errors.append(f"{path.name}: image nearly blank var={variance:.1f}")
                if colors < 24:
                    errors.append(f"{path.name}: too few colors {colors}")
                checked.append(name)
        except Exception as exc:
            errors.append(f"{path.name}: {exc}")
    if errors:
        for error in errors:
            print("SHOT_FAIL", error, file=sys.stderr)
        print(f"SHOT_FAIL checked={len(checked)} issues={len(errors)}")
        return 1
    print(f"SHOT_OK count={len(checked)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
