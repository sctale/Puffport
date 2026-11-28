#!/usr/bin/env python3
"""从项目实际用字生成 Noto Sans SC 子集，控制 APK 包体。

扫描 scripts/、data/、scenes/、specs/ui-copy.md 的全部字符，加上 ASCII、
方向箭头、星级与常用符号，调用 fontTools 生成 assets/fonts/NotoSansSC-Subset.ttf。
用法：python tools/font_subset.py [--check]
--check 只统计字符数，不写文件。
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIRS = ("scripts", "data", "scenes")
EXTRA_GLOBS = ("*.md", "specs/*.md", "docs/*.md")
TEXT_SUFFIXES = {".gd", ".json", ".tscn", ".tres", ".md", ".cfg", ".godot"}
SAFETY = (
    "".join(chr(c) for c in range(0x20, 0x7F))
    + "　，。、；：？！“”‘’（）《》【】…—·～￥%‰°±×÷≤≥≠≈∞"
    + "←→↑↓↖↗↘↙★☆●○◆◇■□▲△▼▽✓"
    + "0123456789０１２３４５６７８９"
    + "泡泡港回收队能量核心豆豆护盾弹药弹匣备用返航背包物资图鉴徽章"
)


def collect_chars() -> tuple[set[str], set[str]]:
    required: set[str] = set(SAFETY)
    for directory in SOURCE_DIRS:
        base = ROOT / directory
        if not base.exists():
            continue
        for path in base.rglob("*"):
            if path.is_file() and path.suffix in TEXT_SUFFIXES:
                required.update(path.read_text(encoding="utf-8", errors="ignore"))
    optional: set[str] = set()
    for pattern in EXTRA_GLOBS:
        for path in ROOT.glob(pattern):
            if path.is_file():
                optional.update(path.read_text(encoding="utf-8", errors="ignore"))
    def clean(chars: set[str]) -> set[str]:
        return {ch for ch in chars if ch.isprintable() and ch not in "\r\n\t"}
    return clean(required), clean(optional)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    required, optional = collect_chars()
    chars = required | optional
    text = "".join(sorted(chars))
    source = ROOT / "assets/fonts/NotoSansSC-VF.ttf"
    target = ROOT / "assets/fonts/NotoSansSC-Subset.ttf"
    print(f"FONT_CHARS required={len(required)} optional={len(optional)} source={source.stat().st_size} bytes")
    if args.check:
        return 0
    from fontTools import subset

    options = subset.Options()
    options.layout_features = ["*"]
    options.name_IDs = ["*"]
    options.name_legacy = True
    options.notdef_outline = True
    font = subset.load_font(str(source), options)
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(text=text)
    subsetter.subset(font)
    subset.save_font(font, str(target), options)
    from fontTools.ttLib import TTFont

    check = TTFont(str(target))
    cmap = check.getBestCmap()
    missing = sorted(ch for ch in required if ord(ch) not in cmap)
    if missing:
        sample = " ".join(f"U+{ord(ch):04X}" for ch in missing[:20])
        print(f"FONT_SUBSET_FAIL missing={len(missing)} sample={sample}")
        return 1
    skipped = sorted(ch for ch in optional if ord(ch) not in cmap)
    print(f"FONT_SUBSET_OK required={len(required)} chars={len(chars)} skipped={len(skipped)} bytes={target.stat().st_size}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
