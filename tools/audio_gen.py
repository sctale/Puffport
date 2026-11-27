#!/usr/bin/env python3
"""Puffport 原创音频生成器：BGM 与全部 SFX 均由本脚本合成，无第三方采样。"""
from __future__ import annotations

import math
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(7070)


def write_wav(name: str, samples: np.ndarray) -> None:
    samples = np.asarray(samples, dtype=np.float64).reshape(-1)
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    if peak > 0:
        samples = samples / peak * 0.82
    pcm = np.clip(samples * 32767.0, -32768, 32767).astype("<i2")
    path = OUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(pcm.tobytes())
    print(f"{name:22s} {samples.size / SR:6.2f}s {path.stat().st_size / 1024:7.1f} KiB")


def t_axis(duration: float) -> np.ndarray:
    return np.arange(int(duration * SR), dtype=np.float64) / SR


def env_ad(duration: float, attack: float, decay: float, power: float = 2.0) -> np.ndarray:
    t = t_axis(duration)
    a = np.clip(t / max(1e-5, attack), 0.0, 1.0)
    d = np.exp(-np.maximum(0.0, t - attack) / max(1e-5, decay))
    return (a * d) ** power


def sine(freq: float, duration: float, phase: float = 0.0) -> np.ndarray:
    t = t_axis(duration)
    return np.sin(2.0 * math.pi * freq * t + phase)


def note_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def lowpass_noise(duration: float, cutoff: float = 0.18, seed: int = 0) -> np.ndarray:
    local = np.random.default_rng(seed)
    noise = local.normal(0.0, 1.0, int(duration * SR))
    # 一阶低通，避免刺耳的高频噪声。
    out = np.empty_like(noise)
    acc = 0.0
    for i, sample in enumerate(noise):
        acc += cutoff * (sample - acc)
        out[i] = acc
    return out


def pan_delay(signal: np.ndarray, delay_s: float, gain: float = 0.24) -> np.ndarray:
    delay = int(delay_s * SR)
    out = signal.copy()
    if delay < len(signal):
        out[delay:] += signal[:-delay] * gain
        delay2 = delay * 2
        if delay2 < len(out):
            out[delay2:] += signal[:-delay2] * gain * 0.35
    return out


def soft_clip(signal: np.ndarray) -> np.ndarray:
    return np.tanh(signal * 1.25) * 0.86


def make_music() -> None:
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4
    bars = 8
    duration = bar * bars
    t = t_axis(duration)
    mix = np.zeros_like(t)
    chords = [
        [60, 64, 67, 71],  # Cmaj7
        [57, 60, 64, 67],  # Am7
        [53, 57, 60, 64],  # Fmaj7
        [55, 59, 62, 65],  # G7
        [60, 64, 67, 71],
        [52, 55, 59, 62],  # Em7
        [53, 57, 60, 64],
        [55, 59, 62, 65],
    ]
    melody = [72, 74, 76, 79, 81, 79, 76, 74, 72, 69, 72, 76, 79, 81, 79, 76]

    # 柔和铺底 pad
    for bar_index, chord in enumerate(chords):
        start = bar_index * bar
        length = bar + 0.35
        local_t = t_axis(length)
        pad = np.zeros_like(local_t)
        for midi in chord:
            freq = note_hz(midi - 12)
            pad += np.sin(2.0 * math.pi * freq * local_t) * 0.16
            pad += np.sin(2.0 * math.pi * freq * 2.0 * local_t) * 0.035
        a = np.clip(local_t / 0.45, 0, 1)
        r = np.clip((length - local_t) / 0.7, 0, 1)
        pad *= a * r
        s = int(start * SR)
        e = min(len(mix), s + len(pad))
        mix[s:e] += pad[: e - s] * 0.32

    # 马林巴/拨奏旋律
    for note_index in range(32):
        start = note_index * beat * 0.5
        if start >= duration:
            break
        midi = melody[note_index % len(melody)]
        freq = note_hz(midi)
        length = min(0.9, duration - start)
        if length <= 0:
            continue
        local_t = t_axis(length)
        env = np.exp(-local_t / 0.24) * 0.7
        pluck = (np.sin(2 * math.pi * freq * local_t) + 0.32 * np.sin(2 * math.pi * freq * 2.01 * local_t) + 0.14 * np.sin(2 * math.pi * freq * 3.99 * local_t)) * env
        pluck *= np.clip(local_t / 0.01, 0, 1)
        s = int(start * SR)
        e = min(len(mix), s + len(pluck))
        mix[s:e] += pluck[: e - s] * 0.22

    # 低音拨奏，每拍一下
    bass_roots = [36, 33, 29, 31, 36, 28, 29, 31]
    for bar_index in range(bars):
        for beat_i in range(4):
            start = bar_index * bar + beat_i * beat
            if start >= duration:
                break
            length = min(0.55, duration - start)
            local_t = t_axis(length)
            freq = note_hz(bass_roots[bar_index])
            env = np.exp(-local_t / 0.18) * np.clip(local_t / 0.012, 0, 1)
            bass = (np.sin(2 * math.pi * freq * local_t) + 0.2 * np.sin(2 * math.pi * freq * 2 * local_t)) * env
            s = int(start * SR)
            e = min(len(mix), s + len(bass))
            mix[s:e] += bass[: e - s] * (0.28 if beat_i in (0, 2) else 0.16)

    # 轻沙锤
    for eighth in range(64):
        start = eighth * beat * 0.5
        if start >= duration:
            break
        length = 0.08
        local = lowpass_noise(length, 0.55, seed=eighth + 91)
        local *= np.exp(-t_axis(length) / 0.026)
        s = int(start * SR)
        e = min(len(mix), s + len(local))
        mix[s:e] += local[: e - s] * (0.035 if eighth % 2 else 0.022)

    # 港口小气泡点缀，给儿童向世界增加一点生气
    bubble_notes = [84, 88, 81, 86, 79, 84]
    for i, midi in enumerate(bubble_notes):
        start = 2.2 + i * 3.6
        if start >= duration:
            break
        length = 0.9
        local_t = t_axis(length)
        freq = note_hz(midi) * (1.0 + 0.08 * np.sin(2 * math.pi * 3.1 * local_t))
        env = np.exp(-local_t / 0.22) * np.clip(local_t / 0.04, 0, 1)
        blip = np.sin(2 * math.pi * freq * local_t) * env
        s = int(start * SR)
        e = min(len(mix), s + len(blip))
        mix[s:e] += blip[: e - s] * 0.08

    mix = pan_delay(mix, 0.19, 0.19)
    # 避免循环接缝突兀：末尾 0.7 秒平滑收，开头 0.25 秒淡入。
    fade_in = int(0.25 * SR)
    fade_out = int(0.7 * SR)
    mix[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    mix[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)
    mix = soft_clip(mix * 1.9)
    write_wav("bgm_port.wav", mix)


def make_sfx() -> None:
    # 枪声
    def shot(duration: float, thump_freq: float, noise_amt: float, brightness: float, seed: int) -> np.ndarray:
        n = int(duration * SR)
        t = np.arange(n) / SR
        env = np.exp(-t / 0.055) * np.clip(t / 0.004, 0, 1)
        body = np.sin(2 * math.pi * thump_freq * np.exp(-t * 4.0) * t)
        noise = lowpass_noise(duration, brightness, seed=seed) * noise_amt
        return soft_clip((body * 0.7 + noise * 0.8) * env)

    write_wav("shot_pistol.wav", shot(0.17, 560, 0.35, 0.6, 1))
    write_wav("shot_smg.wav", shot(0.11, 690, 0.55, 0.8, 2))
    write_wav("shot_rifle.wav", shot(0.17, 430, 0.65, 0.5, 3))
    write_wav("shot_shotgun.wav", shot(0.34, 210, 0.85, 0.3, 4))
    write_wav("shot_marksman.wav", shot(0.28, 340, 0.5, 0.9, 5))
    write_wav("shot_lmg.wav", shot(0.12, 390, 0.65, 0.45, 6))

    t = t_axis(0.5)
    launch_env = np.exp(-t / 0.12) * np.clip(t / 0.005, 0, 1)
    launch = np.sin(2 * math.pi * (120 - 60 * t) * t) * launch_env + lowpass_noise(0.5, 0.18, seed=7) * launch_env * 0.6
    write_wav("shot_launcher.wav", soft_clip(launch * 1.1))

    t = t_axis(0.6)
    sweep = np.sin(2 * math.pi * (180 + 2400 * t ** 2) * t) * np.exp(-t / 0.14) * np.clip(t / 0.01, 0, 1)
    zap = sweep + lowpass_noise(0.6, 0.85, seed=8) * np.exp(-t / 0.04) * 0.32
    write_wav("shot_rail.wav", soft_clip(zap * 1.25))

    # 命中
    t = t_axis(0.22)
    ping = (np.sin(2 * math.pi * 1480 * t) * 0.55 + np.sin(2 * math.pi * 760 * t) * 0.25) * np.exp(-t / 0.07)
    tick = lowpass_noise(0.22, 0.8, seed=9) * np.exp(-t / 0.025) * 0.4
    write_wav("hit.wav", soft_clip((ping + tick) * 1.4))

    # 泡泡破裂
    t = t_axis(0.42)
    freq = 320 * np.exp(t * 4.5)
    pop = np.sin(2 * math.pi * freq * t) * np.exp(-t / 0.09) * 0.8
    pop += lowpass_noise(0.42, 0.65, seed=10) * np.exp(-t / 0.04) * 0.3
    write_wav("pop.wav", soft_clip(pop * 1.4))

    # 拾取、修理、补给
    def chime(notes: list[float], step: float = 0.075, length: float = 0.65) -> np.ndarray:
        samples = np.zeros(int(length * SR))
        for i, midi in enumerate(notes):
            start = int(i * step * SR)
            local_t = t_axis(0.42)
            env = np.exp(-local_t / 0.14) * np.clip(local_t / 0.008, 0, 1)
            tone = (np.sin(2 * math.pi * note_hz(midi) * local_t) + 0.22 * np.sin(2 * math.pi * note_hz(midi + 12) * local_t)) * env
            end = min(len(samples), start + len(tone))
            samples[start:end] += tone[: end - start]
        return samples

    write_wav("pickup.wav", chime([76, 83], 0.06, 0.7))
    write_wav("repair.wav", chime([72, 76, 79, 84], 0.065, 0.85))
    write_wav("ammo.wav", chime([84, 88], 0.04, 0.38) * 0.55)
    write_wav("success.wav", chime([72, 76, 79, 84, 88], 0.12, 1.35))
    write_wav("fail.wav", chime([69, 67, 64], 0.16, 1.1) * 0.7)

    # 跳跃
    t = t_axis(0.24)
    whoosh = lowpass_noise(0.24, 0.32, seed=12) * np.exp(-t / 0.08) * np.clip(t / 0.01, 0, 1)
    whoosh += np.sin(2 * math.pi * (220 + 500 * t) * t) * np.exp(-t / 0.1) * 0.12
    write_wav("jump.wav", soft_clip(whoosh * 1.0))

    # 脚步：短促、柔软，不抢枪声与拾取提示。
    t = t_axis(0.12)
    step_env = np.exp(-t / 0.028) * np.clip(t / 0.004, 0, 1)
    step = np.sin(2.0 * math.pi * (150 - 70 * t) * t) * step_env * 0.55
    step += lowpass_noise(0.12, 0.45, seed=14) * step_env * 0.35
    write_wav("step.wav", soft_clip(step))

    # 受击
    t = t_axis(0.38)
    hurt = np.sin(2 * math.pi * (240 - 120 * t) * t) * np.exp(-t / 0.12)
    hurt += lowpass_noise(0.38, 0.35, seed=13) * np.exp(-t / 0.06) * 0.35
    write_wav("hurt.wav", soft_clip(hurt * 1.2))

    # 返航门
    t = t_axis(1.2)
    gate = np.sin(2 * math.pi * (440 + 220 * np.sin(2 * math.pi * 1.4 * t) * t) * t) * 0.2
    gate += np.sin(2 * math.pi * 660 * t) * 0.08
    gate *= np.clip(t / 0.25, 0, 1) * np.clip((1.2 - t) / 0.4, 0, 1)
    write_wav("gate.wav", pan_delay(gate, 0.16, 0.22) * 1.1)

    # 爆炸
    t = t_axis(0.72)
    boom = np.sin(2 * math.pi * (110 - 55 * t) * t) * np.exp(-t / 0.16)
    crackle = lowpass_noise(0.72, 0.22, seed=14) * np.exp(-t / 0.1) * 0.8
    write_wav("explosion.wav", soft_clip((boom + crackle) * 1.2))

    # 工具释放
    t = t_axis(0.5)
    tool = lowpass_noise(0.5, 0.45, seed=15) * np.exp(-t / 0.12)
    tool += np.sin(2 * math.pi * (360 + 240 * np.sin(np.pi * t / 0.5)) * t) * np.exp(-t / 0.16) * 0.2
    write_wav("tool.wav", soft_clip(tool * 1.25))

    # UI 点击
    t = t_axis(0.075)
    ui = np.sin(2 * math.pi * 780 * t) * np.exp(-t / 0.018)
    write_wav("ui.wav", soft_clip(ui * 0.8))

    # 换弹机械声
    t = t_axis(0.36)
    reload = np.zeros_like(t)
    for offset, freq in [(0.0, 310), (0.15, 520)]:
        start = int(offset * SR)
        local = t_axis(0.09)
        click = np.sin(2 * math.pi * freq * local) * np.exp(-local / 0.014)
        end = min(len(reload), start + len(click))
        reload[start:end] += click[: end - start]
    reload += lowpass_noise(0.36, 0.7, seed=16) * 0.06
    write_wav("reload.wav", soft_clip(reload))


if __name__ == "__main__":
    make_music()
    make_sfx()
