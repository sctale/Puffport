#!/usr/bin/env python3
"""适龄与安全内容检查：不把广告、内购、外链、真实枪械品牌或暴力词带进运行时。"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BAD_TEXT = [
    "抽卡", "充值", "支付", "付费抽奖", "广告位", "广告弹窗",
    "血液", "血花", "断肢", "尸体", "爆头", "杀死", "屠杀",
    "三角洲", "Delta Force", "GTI", "曼德尔砖",
    "陌生人匹配", "私聊", "排行榜",
]
BAD_CODE = [
    "HTTPRequest", "HTTPClient", "WebSocket", "WebSocketPeer", "XMLHttpRequest",
    "wx.request", "wx.login", "wx.createRewardedVideoAd", "open_url",
]
NETWORK_URL = re.compile(r"https?://", re.IGNORECASE)
TEXT_EXT = {".gd", ".json", ".cfg", ".md"}
SCAN_DIRS = ["data", "scripts"]
ROOT_FILES = ["project.godot"]
SKIP_PARTS = {".godot", "build", "docs", "reference", "keystone", "keystore", ".git"}


def fail(messages: list[str], message: str) -> None:
    messages.append(message)


def main() -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass
    messages: list[str] = []
    scanned: list[Path] = []
    for directory in SCAN_DIRS:
        for path in (ROOT / directory).rglob("*"):
            if path.is_file() and path.suffix.lower() in TEXT_EXT:
                scanned.append(path)
    for name in ROOT_FILES:
        path = ROOT / name
        if path.is_file():
            scanned.append(path)

    for path in scanned:
        if any(part in SKIP_PARTS for part in path.parts):
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        if path.suffix.lower() == ".json":
            try:
                data = json.loads(text)
            except json.JSONDecodeError as exc:
                fail(messages, f"{path}: invalid JSON ({exc})")
                continue
            for value in _walk_strings(data):
                for bad in BAD_TEXT:
                    if bad.lower() in value.lower():
                        fail(messages, f"{path}: unsafe term {bad!r} in {value[:80]!r}")
        else:
            for bad in BAD_TEXT:
                if bad.lower() in text.lower():
                    fail(messages, f"{path}: unsafe term {bad!r}")
            for bad in BAD_CODE:
                if bad in text:
                    fail(messages, f"{path}: network API {bad}")
            for match in NETWORK_URL.finditer(text):
                fail(messages, f"{path}: network URL {match.group(0)}")
        if path.name == "project.config.json":
            fail(messages, f"{path}: mini-game config not allowed in Android slice")

    manifest = ROOT / "assets" / "LICENSE-MANIFEST.md"
    if not manifest.is_file():
        fail(messages, "missing assets/LICENSE-MANIFEST.md")
    font_license = ROOT / "assets" / "fonts" / "OFL-NotoSansSC.txt"
    if not font_license.is_file():
        fail(messages, "missing Noto Sans SC OFL license")
    if not (ROOT / "assets" / "audio" / "bgm_port.ogg").is_file() and not (ROOT / "assets" / "audio" / "bgm_port.wav").is_file():
        fail(messages, "missing original BGM")

    # 敏感配置允许存在本地用于构建，但绝不能进入 Git 跟踪。
    for relative in ["keystore.properties", "export_presets.cfg"]:
        try:
            tracked = subprocess.run(
                ["git", "-C", str(ROOT), "ls-files", "--error-unmatch", relative],
                capture_output=True,
                text=True,
                encoding="utf-8",
            )
            if tracked.returncode == 0:
                fail(messages, f"sensitive config is tracked by Git: {relative}")
        except Exception:
            # 无 git 的导出工作区不阻止构建。
            pass

    if messages:
        for message in messages:
            print("CONTENT_FAIL", message, file=sys.stderr)
        print(f"CONTENT_FAIL files={len(scanned)} issues={len(messages)}")
        return 1
    print(f"CONTENT_OK files={len(scanned)}")
    return 0


def _walk_strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for item in value.values():
            yield from _walk_strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from _walk_strings(item)


if __name__ == "__main__":
    raise SystemExit(main())
