#!/usr/bin/env python3
"""Original procedural dark-fantasy music & SFX synthesizer for Demonfall: Last Bastion.
Uses pure Python stdlib (math/random/struct/wave) + oggenc for compact mobile OGG files.
100% original synthesized audio — zero external samples or copyrights.
"""
import math
import os
import random
import struct
import subprocess
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
os.makedirs(MUSIC_DIR, exist_ok=True)
os.makedirs(SFX_DIR, exist_ok=True)

SR = 22050  # Compact & clean for mobile SFX/loops


def write_ogg(samples, out_path, sr=SR, q=3):
    wav_path = out_path.replace(".ogg", ".tmp.wav")
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / max(peak, 0.001)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s * scale))
            frames += struct.pack("<h", int(v * 32767))
        wf.writeframes(bytes(frames))
    subprocess.run(["oggenc", "-Q", "-q", str(q), "-o", out_path, wav_path], check=True)
    os.remove(wav_path)


def env_ad(t, dur, a=0.01, r=0.15):
    if t < a:
        return t / max(a, 1e-4)
    if t > dur - r:
        return max(0.0, (dur - t) / max(r, 1e-4))
    return 1.0


def soft_pad(freq, dur, sr=SR):
    n = int(dur * sr)
    out = [0.0] * n
    for i in range(n):
        t = i / sr
        fade = env_ad(t, dur, 0.35, 0.45)
        vib = 1.0 + 0.003 * math.sin(2 * math.pi * 4.2 * t)
        val = (
            0.50 * math.sin(2 * math.pi * freq * vib * t)
            + 0.25 * math.sin(2 * math.pi * freq * 1.004 * t)
            + 0.16 * math.sin(2 * math.pi * freq * 0.5 * t)
            + 0.09 * math.sin(2 * math.pi * freq * 2.0 * t)
        )
        out[i] = val * fade * 0.35
    return out


def mix_into(buf, start_sec, src, gain=1.0):
    si = int(start_sec * SR)
    n = len(buf)
    for j, v in enumerate(src):
        idx = si + j
        if 0 <= idx < n:
            buf[idx] += v * gain


def harp_note(freq, dur=0.9):
    n = int(dur * SR)
    out = [0.0] * n
    for i in range(n):
        t = i / SR
        e = math.exp(-t * 4.5) * min(1.0, t / 0.006)
        out[i] = (
            0.62 * math.sin(2 * math.pi * freq * t)
            + 0.26 * math.sin(2 * math.pi * freq * 2 * t) * math.exp(-t * 3.0)
            + 0.12 * math.sin(2 * math.pi * freq * 3 * t) * math.exp(-t * 6.0)
        ) * e
    return out


def war_drum(dur=0.45, f0=105.0, f1=42.0):
    n = int(dur * SR)
    out = [0.0] * n
    phase = 0.0
    rng = random.Random(int(f0 * 100))
    for i in range(n):
        t = i / SR
        freq = f1 + (f0 - f1) * math.exp(-t * 14.0)
        phase += 2 * math.pi * freq / SR
        e = math.exp(-t * 7.5) * min(1.0, t / 0.004)
        click = (rng.random() * 2 - 1) * math.exp(-t * 40.0) * 0.35
        out[i] = (math.sin(phase) * 0.85 + click) * e
    return out


def make_loop(filename, chords, tempo_bpm, style):
    beat = 60.0 / tempo_bpm
    bar = beat * 4
    total_dur = bar * len(chords)
    buf = [0.0] * int(total_dur * SR)
    rng = random.Random(hash(filename) & 0xFFFF)

    for bi, chord in enumerate(chords):
        t0 = bi * bar
        for f in chord:
            mix_into(buf, t0, soft_pad(f, bar + 0.3), 0.28)
        # Harp / bell arpeggio
        steps = 8 if style != "boss" else 16
        step_dt = bar / steps
        for s in range(steps):
            note = chord[s % len(chord)] * (2.0 if (s // len(chord)) % 2 == 1 else 1.0)
            mix_into(buf, t0 + s * step_dt, harp_note(note, 0.7 if style != "underworld" else 1.1),
                     0.18 if style != "underworld" else 0.14)
        # Percussion
        if style == "wasteland":
            for b in [0, 1.5, 2, 3, 3.5]:
                mix_into(buf, t0 + b * beat, war_drum(0.4, 110 if b == 0 else 88, 38), 0.42 if b == 0 else 0.26)
        elif style == "boss":
            for b in [0, 0.5, 1, 2, 2.5, 3, 3.5]:
                mix_into(buf, t0 + b * beat, war_drum(0.32, 130 if b in (0, 2) else 95, 36), 0.46 if b in (0, 2) else 0.28)
        elif style == "forest":
            for b in [0, 2]:
                mix_into(buf, t0 + b * beat, war_drum(0.5, 82, 38), 0.20)
        # Subtle atmospheric chime on bar 0/2
        if style in ("menu", "underworld") and bi % 2 == 0:
            mix_into(buf, t0 + 0.1, harp_note(chord[-1] * 4, 1.6), 0.10)

    # Seamless crossfade tail
    xf = int(0.2 * SR)
    for i in range(xf):
        a = i / xf
        buf[i] = buf[i] * a + buf[-xf + i] * (1.0 - a)
    buf = buf[:-xf]
    write_ogg(buf, os.path.join(MUSIC_DIR, filename), q=3)


def make_fanfare(filename, notes, dur_each=0.22):
    total = len(notes) * dur_each + 0.9
    buf = [0.0] * int(total * SR)
    for i, f in enumerate(notes):
        mix_into(buf, i * dur_each, harp_note(f, 0.95), 0.48)
        mix_into(buf, i * dur_each, soft_pad(f * 0.5, 0.9), 0.30)
    write_ogg(buf, os.path.join(MUSIC_DIR, filename), q=3)


def make_sfx():
    rng = random.Random(42)

    def gen(name, dur, fn):
        n = int(dur * SR)
        samples = [fn(i / SR, dur, rng) for i in range(n)]
        write_ogg(samples, os.path.join(SFX_DIR, name), q=3)

    # UI
    gen("sfx_ui_click.ogg", 0.07, lambda t, d, r: math.sin(2 * math.pi * (680 - 220 * t / d) * t) * math.exp(-t * 48))
    gen("sfx_ui_confirm.ogg", 0.18, lambda t, d, r: (math.sin(2 * math.pi * 523 * t) + (math.sin(2 * math.pi * 784 * t) if t > 0.06 else 0)) * math.exp(-t * 14))
    gen("sfx_ui_error.ogg", 0.22, lambda t, d, r: math.sin(2 * math.pi * (185 - 50 * t / d) * t) * env_ad(t, d, 0.01, 0.08) * 0.7)

    # Build / upgrade / sell
    gen("sfx_tower_build.ogg", 0.28, lambda t, d, r: (math.sin(2 * math.pi * (130 - 65 * t / d) * t) * 0.65 + (r.random() * 2 - 1) * math.exp(-t * 24) * 0.45 + math.sin(2 * math.pi * 587 * max(0, t - 0.08)) * (1 if t > 0.08 else 0) * math.exp(-max(0, t - 0.08) * 18) * 0.35) * math.exp(-t * 7))
    gen("sfx_tower_upgrade.ogg", 0.42, lambda t, d, r: (math.sin(2 * math.pi * (440 + 440 * min(1, t / 0.28)) * t) + 0.4 * math.sin(2 * math.pi * 880 * t)) * math.exp(-t * 5.5) * min(1, t / 0.01))
    gen("sfx_tower_sell.ogg", 0.28, lambda t, d, r: (math.sin(2 * math.pi * 1046 * t) * (1 if t < 0.1 else 0) + math.sin(2 * math.pi * 1318 * t) * (1 if t >= 0.08 else 0)) * math.exp(-t * 11))

    # Attacks
    gen("sfx_arrow.ogg", 0.11, lambda t, d, r: ((r.random() * 2 - 1) * 0.45 + math.sin(2 * math.pi * (920 - 520 * t / d) * t) * 0.55) * math.exp(-t * 32))
    gen("sfx_fire.ogg", 0.26, lambda t, d, r: ((r.random() * 2 - 1) * 0.65 + math.sin(2 * math.pi * (180 - 90 * t / d) * t) * 0.35) * env_ad(t, d, 0.015, 0.14))
    gen("sfx_ice.ogg", 0.22, lambda t, d, r: (math.sin(2 * math.pi * 1680 * t) * 0.4 + math.sin(2 * math.pi * 2240 * t) * 0.35 + (r.random() * 2 - 1) * 0.25) * math.exp(-t * 14))
    gen("sfx_cannon.ogg", 0.38, lambda t, d, r: (math.sin(2 * math.pi * (120 * math.exp(-t * 8) + 34) * t) * 0.8 + (r.random() * 2 - 1) * math.exp(-t * 10) * 0.55) * math.exp(-t * 5.5))
    gen("sfx_lightning.ogg", 0.24, lambda t, d, r: ((r.random() * 2 - 1) * (0.7 + 0.3 * math.sin(2 * math.pi * 68 * t)) + math.sin(2 * math.pi * (1400 - 900 * t / d) * t) * 0.3) * math.exp(-t * 11))
    gen("sfx_holy.ogg", 0.32, lambda t, d, r: (math.sin(2 * math.pi * 587 * t) * 0.45 + math.sin(2 * math.pi * 880 * t) * 0.35 + math.sin(2 * math.pi * 1175 * t) * 0.25) * env_ad(t, d, 0.02, 0.20))

    # Combat events
    gen("sfx_hit.ogg", 0.08, lambda t, d, r: ((r.random() * 2 - 1) * 0.4 + math.sin(2 * math.pi * (240 - 160 * t / d) * t) * 0.6) * math.exp(-t * 36))
    gen("sfx_enemy_die.ogg", 0.18, lambda t, d, r: (math.sin(2 * math.pi * (260 - 190 * t / d) * t) * 0.6 + (r.random() * 2 - 1) * 0.35) * math.exp(-t * 16))
    gen("sfx_boss_roar.ogg", 0.85, lambda t, d, r: (math.sin(2 * math.pi * (78 - 22 * t / d + 8 * math.sin(2 * math.pi * 18 * t)) * t) * 0.65 + (r.random() * 2 - 1) * 0.4) * env_ad(t, d, 0.06, 0.35))
    gen("sfx_heal.ogg", 0.30, lambda t, d, r: (math.sin(2 * math.pi * (523 + 310 * t / d) * t) * 0.55 + math.sin(2 * math.pi * (784 + 260 * t / d) * t) * 0.35) * env_ad(t, d, 0.03, 0.18))
    gen("sfx_bastion_hit.ogg", 0.34, lambda t, d, r: (math.sin(2 * math.pi * (95 - 50 * t / d) * t) * 0.75 + math.sin(2 * math.pi * 145 * t) * 0.25 + (r.random() * 2 - 1) * 0.3) * math.exp(-t * 8))
    gen("sfx_wave_start.ogg", 0.55, lambda t, d, r: (math.sin(2 * math.pi * 146.8 * t) * 0.55 + math.sin(2 * math.pi * 220 * t) * 0.45) * env_ad(t, d, 0.08, 0.25))

    # Commander Abilities
    gen("sfx_ability_holy.ogg", 0.65, lambda t, d, r: (math.sin(2 * math.pi * 587 * t) * 0.4 + math.sin(2 * math.pi * 880 * t) * 0.35 + math.sin(2 * math.pi * 1175 * t) * 0.25 + (r.random() * 2 - 1) * math.exp(-t * 6) * 0.35) * env_ad(t, d, 0.02, 0.35))
    gen("sfx_ability_freeze.ogg", 0.60, lambda t, d, r: (math.sin(2 * math.pi * (1900 - 1100 * t / d) * t) * 0.45 + math.sin(2 * math.pi * 1244 * t) * 0.35 + (r.random() * 2 - 1) * 0.25) * env_ad(t, d, 0.03, 0.30))
    gen("sfx_ability_meteor.ogg", 0.85, lambda t, d, r: (math.sin(2 * math.pi * (160 * math.exp(-t * 5) + 32) * t) * 0.8 + (r.random() * 2 - 1) * math.exp(-t * 3.5) * 0.65) * env_ad(t, d, 0.02, 0.40))


def main():
    # D minor, Bb major, G minor, A major — classic heroic dark fantasy progression
    dm = [146.83, 174.61, 220.00]
    bb = [116.54, 146.83, 174.61]
    gm = [130.81, 155.56, 196.00]
    a_maj = [110.00, 138.59, 164.81]
    eb = [155.56, 196.00, 233.08]
    c_min = [130.81, 155.56, 196.00]

    make_loop("music_menu.ogg", [dm, bb, gm, a_maj], 72, "menu")
    make_loop("music_forest.ogg", [dm, gm, bb, a_maj], 92, "forest")
    make_loop("music_wasteland.ogg", [dm, eb, bb, a_maj], 112, "wasteland")
    make_loop("music_underworld.ogg", [c_min, gm, bb, a_maj], 82, "underworld")
    make_loop("music_boss.ogg", [dm, dm, eb, a_maj], 128, "boss")
    make_fanfare("music_victory.ogg", [293.66, 369.99, 440.00, 587.33], 0.20)
    make_fanfare("music_defeat.ogg", [293.66, 261.63, 233.08, 196.00], 0.30)
    make_sfx()
    print("Audio generation complete!")


if __name__ == "__main__":
    main()
