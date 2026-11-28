#!/usr/bin/env python3
"""截图硬门禁：清单、sidecar 哈希、版本/HEAD/seed 与源码新鲜度。"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parent.parent
SOURCE_DIRS = ("scripts", "data", "scenes")
SOURCE_FILES = ("project.godot", "design.qa.yaml", "DESIGN.md")


def project_version(root: Path) -> str:
    text = (root / "project.godot").read_text(encoding="utf-8")
    match = re.search(r'config/version="([^"]+)"', text)
    if not match:
        raise ValueError("project.godot 缺少 config/version")
    return match.group(1)


def git_head(root: Path) -> str:
    try:
        result = subprocess.run(
            ["git", "-C", str(root), "rev-parse", "HEAD"],
            capture_output=True, text=True, encoding="utf-8", timeout=10,
        )
        return result.stdout.strip() if result.returncode == 0 else "unknown"
    except Exception:
        return "unknown"


def expected_shots(root: Path) -> list[tuple[str, Path, tuple[int, int]]]:
    """读取 design.qa.yaml 的 screens 段，不依赖额外 YAML 包。"""
    text = (root / "design.qa.yaml").read_text(encoding="utf-8")
    in_screens = False
    current: str | None = None
    rows: dict[str, dict[str, str]] = {}
    for raw in text.splitlines():
        if re.match(r"^screens:\s*$", raw):
            in_screens = True
            continue
        if in_screens and raw and not raw.startswith(" "):
            break
        if not in_screens:
            continue
        screen = re.match(r"^  ([A-Za-z0-9_-]+):\s*$", raw)
        if screen:
            current = screen.group(1)
            rows[current] = {}
            continue
        if current:
            prop = re.match(r"^    (command|viewport|artifact):\s*(.+?)\s*$", raw)
            if prop:
                rows[current][prop.group(1)] = prop.group(2).strip('"\'')
    expected: list[tuple[str, Path, tuple[int, int]]] = []
    for name, row in rows.items():
        artifact = row.get("artifact", "")
        viewport = re.fullmatch(r"\[(\d+),\s*(\d+)\]", row.get("viewport", ""))
        if not artifact or not viewport:
            raise ValueError(f"design.qa.yaml 的 {name} 缺少 artifact/viewport")
        expected.append((name, root / artifact, (int(viewport.group(1)), int(viewport.group(2)))))
    if not expected:
        raise ValueError("design.qa.yaml 没有截图清单")
    # SPEC-0015 要求 18 张；兼容旧 YAML 漏登记的 keyart。
    if not any(name == "keyart" for name, _, _ in expected):
        expected.append(("keyart", root / "docs/shots/ui_keyart.png", (1280, 720)))
    return expected


def source_hash(root: Path) -> str:
    digest = hashlib.sha256()
    for directory in SOURCE_DIRS:
        base = root / directory
        if base.exists():
            for path in sorted(path for path in base.rglob("*") if path.is_file()):
                digest.update(("res://" + path.relative_to(root).as_posix()).encode("utf-8"))
                digest.update(path.read_bytes())
    for name in SOURCE_FILES:
        path = root / name
        if path.exists():
            digest.update(("res://" + name).encode("utf-8"))
            digest.update(path.read_bytes())
    return digest.hexdigest()


def newest_source_mtime(root: Path) -> int:
    paths: list[Path] = [root / name for name in SOURCE_FILES]
    for directory in SOURCE_DIRS:
        base = root / directory
        if base.exists():
            paths.extend(path for path in base.rglob("*") if path.is_file())
    return max((path.stat().st_mtime_ns for path in paths if path.exists()), default=0)


def check(root: Path) -> tuple[list[str], int]:
    errors: list[str] = []
    checked = 0
    version = project_version(root)
    head = git_head(root)
    source_mtime = newest_source_mtime(root)
    source_digest = source_hash(root)
    for name, path, viewport in expected_shots(root):
        if not path.is_file():
            errors.append(f"missing shot {path.name}")
            continue
        try:
            with Image.open(path) as image:
                image.load()
                if image.size != viewport:
                    errors.append(f"{path.name}: size {image.size} != {viewport}")
                rgb = image.convert("RGB")
                variance = sum(ImageStat.Stat(rgb).var) / 3.0
                colors = len(rgb.resize((160, 90)).getcolors(maxcolors=160 * 90) or [])
                if path.stat().st_size < 18_000:
                    errors.append(f"{path.name}: file too small")
                if variance < 80.0:
                    errors.append(f"{path.name}: image nearly blank var={variance:.1f}")
                if colors < 24:
                    errors.append(f"{path.name}: too few colors {colors}")
            if path.stat().st_mtime_ns <= source_mtime:
                errors.append(f"{path.name}: stale; image mtime must be newer than all sources")
            sidecar = path.with_suffix(".json")
            if not sidecar.is_file():
                errors.append(f"missing sidecar {sidecar.name}")
                continue
            metadata = json.loads(sidecar.read_text(encoding="utf-8"))
            required = {"version", "git_head", "seed", "sha256", "size", "source_hash"}
            if not required.issubset(metadata):
                errors.append(f"{sidecar.name}: missing fields {sorted(required - metadata.keys())}")
                continue
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            if metadata["sha256"] != digest:
                errors.append(f"{sidecar.name}: sha256 mismatch")
            if metadata["version"] != version:
                errors.append(f"{sidecar.name}: version {metadata['version']} != {version}")
            if metadata["source_hash"] != source_digest:
                errors.append(f"{sidecar.name}: source_hash mismatch")
            if not isinstance(metadata["seed"], int) or metadata["seed"] < 0:
                errors.append(f"{sidecar.name}: invalid seed")
            if tuple(metadata["size"]) != viewport:
                errors.append(f"{sidecar.name}: size {metadata['size']} != {viewport}")
            if sidecar.stat().st_mtime_ns < path.stat().st_mtime_ns:
                errors.append(f"{sidecar.name}: older than image")
            checked += 1
        except Exception as exc:
            errors.append(f"{path.name}: {exc}")
    return errors, checked


def self_test() -> int:
    """在临时目录构造反例，验证缺图、旧图、篡改和版本漂移都会红。"""
    with tempfile.TemporaryDirectory(prefix="puffport-shot-selftest-") as temporary:
        root = Path(temporary)
        (root / "docs/shots").mkdir(parents=True)
        (root / "scripts").mkdir()
        (root / "project.godot").write_text('[application]\nconfig/version="0.7.2"\n', encoding="utf-8")
        (root / "design.qa.yaml").write_text(
            "screens:\n  home:\n    command: godot --path . -- --shot=home\n"
            "    viewport: [1280, 720]\n    artifact: docs/shots/ui_home.png\n"
            "  keyart:\n    command: godot --path . -- --shot=keyart\n"
            "    viewport: [1280, 720]\n    artifact: docs/shots/ui_keyart.png\n", encoding="utf-8",
        )
        (root / "DESIGN.md").write_text("test", encoding="utf-8")
        source = root / "scripts/main.gd"
        source.write_text("test", encoding="utf-8")
        image = Image.new("RGB", (1280, 720))
        image.putdata([((x * 17 + y * 13) % 256, (x * 7 + y * 29) % 256, (x * 3 + y * 11) % 256) for y in range(720) for x in range(1280)])
        shot = root / "docs/shots/ui_home.png"
        image.save(shot)
        metadata = {"version": "0.7.2", "git_head": "unknown", "seed": 7070,
                    "sha256": hashlib.sha256(shot.read_bytes()).hexdigest(), "size": [1280, 720],
                    "source_hash": source_hash(root)}
        sidecar = shot.with_suffix(".json")
        sidecar.write_text(json.dumps(metadata), encoding="utf-8")
        keyart = root / "docs/shots/ui_keyart.png"
        keyart.write_bytes(shot.read_bytes())
        keyart_metadata = dict(metadata)
        keyart.with_suffix(".json").write_text(json.dumps(keyart_metadata), encoding="utf-8")
        errors, count = check(root)
        assert not errors and count == 2, errors
        source.write_text("changed", encoding="utf-8")
        errors, _ = check(root)
        assert any("stale" in error for error in errors), errors
        assert any("source_hash" in error for error in errors), errors
        metadata["sha256"] = "0" * 64
        sidecar.write_text(json.dumps(metadata), encoding="utf-8")
        errors, _ = check(root)
        assert any("sha256 mismatch" in error for error in errors), errors
        metadata["sha256"] = hashlib.sha256(shot.read_bytes()).hexdigest()
        metadata["version"] = "0.8.0"
        sidecar.write_text(json.dumps(metadata), encoding="utf-8")
        errors, _ = check(root)
        assert any("version" in error for error in errors), errors
        sidecar.unlink()
        errors, _ = check(root)
        assert any("missing sidecar" in error for error in errors), errors
    print("SHOT_SELFTEST_OK count=6")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass
    if args.self_test:
        return self_test()
    try:
        errors, checked = check(args.root.resolve())
    except Exception as exc:
        print(f"SHOT_FAIL {exc}", file=sys.stderr)
        print("SHOT_FAIL checked=0 issues=1")
        return 1
    if errors:
        for error in errors:
            print("SHOT_FAIL", error, file=sys.stderr)
        print(f"SHOT_FAIL checked={checked} issues={len(errors)}")
        return 1
    print(f"SHOT_OK count={checked}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
