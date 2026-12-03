#!/usr/bin/env python3
"""Placeholder sound effects and looping music, synthesized (issue #74).

    python3 tools/sound_gen.py            # writes game/assets/placeholder/sfx/*.ogg and music/*.ogg

Chiptune-style, like the pixel art: square, triangle and noise voices. Every
sound is made from code and a fixed seed, so a rerun writes the same files.
The music tracks loop seamlessly (a whole number of bars; notes that ring
past the end are folded back onto the start), and the game sets them to
loop. Needs ffmpeg with libvorbis (OGG keeps the web build small).
A composer's tracks and real recordings replace these: put them in
game/assets/music/ and game/assets/sfx/ with the same names.
"""
import math
import os
import random
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX = os.path.join(ROOT, "game", "assets", "placeholder", "sfx")
MUSIC = os.path.join(ROOT, "game", "assets", "placeholder", "music")
RATE = 32000


# --- Voices --------------------------------------------------------------------------

def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def t_axis(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def square(f, seconds, duty=0.5):
    t = t_axis(seconds)
    if np.ndim(f):
        phase = np.cumsum(f) / RATE
    else:
        phase = f * t
    return np.where((phase % 1.0) < duty, 1.0, -1.0)


def triangle(f, seconds):
    t = t_axis(seconds)
    phase = (np.cumsum(f) / RATE) if np.ndim(f) else f * t
    return 4.0 * np.abs((phase % 1.0) - 0.5) - 1.0


def sine(f, seconds):
    t = t_axis(seconds)
    phase = (np.cumsum(f) / RATE) if np.ndim(f) else f * t
    return np.sin(2 * np.pi * phase)


def noise(seconds, seed=1, colour=0.0):
    rng = np.random.default_rng(seed)
    n = rng.uniform(-1, 1, int(RATE * seconds))
    if colour > 0:
        # Simple low-pass: darker noise (surf, snores).
        out = np.empty_like(n)
        acc = 0.0
        a = colour
        for i, v in enumerate(n):
            acc = acc * a + v * (1 - a)
            out[i] = acc
        n = out / max(np.max(np.abs(out)), 1e-6)
    return n


def env(n, attack=0.005, decay=0.1, sustain=0.6, release=0.05, length=None):
    """ADSR over n samples."""
    a = int(attack * RATE)
    d = int(decay * RATE)
    r = int(release * RATE)
    s_len = max(n - a - d - r, 0)
    parts = [np.linspace(0, 1, max(a, 1), endpoint=False),
             np.linspace(1, sustain, max(d, 1), endpoint=False),
             np.full(s_len, sustain),
             np.linspace(sustain, 0, max(r, 1))]
    e = np.concatenate(parts)
    return e[:n] if len(e) >= n else np.pad(e, (0, n - len(e)))


def fade(n, power=2.0):
    return (1.0 - np.arange(n) / max(n, 1)) ** power


def sweep(f0, f1, seconds, curve=1.0):
    n = int(RATE * seconds)
    u = np.linspace(0, 1, n) ** curve
    return f0 * (f1 / f0) ** u


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(sound, seconds_in, total):
    out = np.zeros(int(RATE * total))
    i = int(RATE * seconds_in)
    seg = sound[:max(len(out) - i, 0)]
    out[i:i + len(seg)] += seg
    return out


def write_wav(path, data, volume=0.8):
    data = np.asarray(data, dtype=float)
    peak = max(np.max(np.abs(data)), 1e-6)
    data = data / peak * volume
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def write_ogg(path, data, volume=0.7):
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "t.wav")
        write_wav(wav, data, volume)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "2", path], check=True)


# --- Sound effects ---------------------------------------------------------------------

def sfx_all():
    s = {}
    # Interface.
    n = int(RATE * 0.05)
    s["ui_tap"] = square(1400, 0.05, 0.25) * fade(n, 3) * 0.5
    s["ui_back"] = square(sweep(900, 600, 0.07), 0.07, 0.25) * fade(int(RATE * 0.07), 2) * 0.5
    # Money: one coin, and a heap.
    coin = mix(square(1976, 0.06, 0.25) * fade(int(RATE * 0.06), 1),
               at(square(2637, 0.22, 0.25) * fade(int(RATE * 0.22), 2), 0.06, 0.28))
    s["coin"] = coin
    heap = np.zeros(int(RATE * 0.7))
    rng = random.Random(4)
    for k in range(7):
        heap += at(coin * (0.9 - k * 0.08), k * 0.07 + rng.uniform(0, 0.02), 0.7)
    s["coins"] = heap
    # Fishing.
    whoosh = noise(0.35, 2) * env(int(RATE * 0.35), 0.12, 0.1, 0.5, 0.15) * 0.6
    plop = sine(sweep(500, 160, 0.12), 0.12) * fade(int(RATE * 0.12), 2)
    s["cast"] = mix(whoosh, at(plop, 0.36, 0.5))
    s["bite"] = mix(sine(sweep(220, 520, 0.08), 0.08) * fade(int(RATE * 0.08), 1),
                    at(sine(sweep(300, 120, 0.15), 0.15) * fade(int(RATE * 0.15), 2), 0.08, 0.25))
    splash = noise(0.45, 3) * env(int(RATE * 0.45), 0.003, 0.08, 0.35, 0.3)
    s["splash"] = mix(splash, sine(sweep(240, 90, 0.2), 0.2) * fade(int(RATE * 0.2), 2) * 0.8)
    s["throw_back"] = mix(sine(sweep(400, 200, 0.1), 0.1) * fade(int(RATE * 0.1)), at(splash * 0.6, 0.12, 0.6))
    clicks = np.zeros(int(RATE * 0.5))
    for k in range(10):
        clicks += at(square(2200 - k * 40, 0.012, 0.3) * fade(int(RATE * 0.012)), k * 0.045, 0.5)
    s["reel"] = clicks
    s["snap"] = mix(square(sweep(1800, 140, 0.25, 0.5), 0.25, 0.3) * fade(int(RATE * 0.25), 1.5),
                    noise(0.08, 5) * fade(int(RATE * 0.08)) * 0.6)
    # Catch fanfare: a rising arpeggio.
    fan = np.zeros(int(RATE * 0.8))
    for k, m in enumerate([72, 76, 79, 84]):
        dur = 0.12 if k < 3 else 0.4
        fan += at(square(freq(m), dur, 0.25) * env(int(RATE * dur), 0.003, 0.05, 0.6, 0.08), k * 0.1, 0.8)
    s["fanfare"] = fan
    esc = np.zeros(int(RATE * 0.6))
    for k, m in enumerate([67, 63, 58]):
        esc += at(triangle(freq(m), 0.18) * env(int(RATE * 0.18), 0.005, 0.05, 0.6, 0.06), k * 0.15, 0.6)
    s["escape"] = esc
    s["pack"] = mix(sine(sweep(160, 70, 0.12), 0.12) * fade(int(RATE * 0.12)), noise(0.05, 7, 0.7) * fade(int(RATE * 0.05)) * 0.5)
    s["shock"] = noise(0.3, 9) * square(60, 0.3, 0.5) * 0.5 + square(sweep(1200, 300, 0.3), 0.3, 0.1) * 0.3
    s["shock"] *= fade(len(s["shock"]), 1)
    # The end of a day.
    low = np.zeros(int(RATE * 0.6))
    for k in range(3):
        low += at(square(440, 0.08, 0.5) * fade(int(RATE * 0.08)), k * 0.18, 0.6)
    s["energy_out"] = low
    lull = np.zeros(int(RATE * 1.6))
    for k, m in enumerate([76, 72, 67, 72]):
        lull += at(sine(freq(m), 0.6) * env(int(RATE * 0.6), 0.02, 0.2, 0.4, 0.3), k * 0.32, 1.6)
    s["sleep"] = lull
    bell = np.zeros(int(RATE * 1.0))
    for k, m in enumerate([79, 84]):
        tone = sine(freq(m), 0.8) + 0.4 * sine(freq(m) * 2.76, 0.8)
        bell += at(tone * fade(int(RATE * 0.8), 2.5), k * 0.16, 1.0)
    s["travel"] = bell
    # The intro: a snore (in and out) and a yawn.
    snore = mix(noise(0.6, 11, 0.93) * env(int(RATE * 0.6), 0.25, 0.1, 0.8, 0.25) * (0.6 + 0.4 * square(38, 0.6, 0.5)),
                at(noise(0.5, 12, 0.85) * env(int(RATE * 0.5), 0.15, 0.1, 0.5, 0.25) * 0.5, 0.75, 1.3))
    s["snore"] = snore
    # A White Roundie's purr (issue #161): a low rumble from the hair on its neck.
    n = int(RATE * 1.1)
    s["rumble"] = (noise(1.1, 21, 0.96) * (0.55 + 0.45 * square(24, 1.1, 0.5)) + 0.35 * sine(55, 1.1)) * env(n, 0.15, 0.2, 0.8, 0.35) * 0.9
    # Bedtime (issue #171): "ptoo", the Steen stick spat out, and its tick.
    n = int(RATE * 0.35)
    ptoo = noise(0.12, 31, 0.6) * env(int(RATE * 0.12), 0.003, 0.05, 0.3, 0.04) * 0.8
    ptoo = mix(ptoo, at(square(sweep(520, 300, 0.1, 1.0), 0.1, 0.3) * env(int(RATE * 0.1), 0.004, 0.04, 0.3, 0.04) * 0.35, 0.02, 0.35))
    tick = sine(freq(88), 0.06) * fade(int(RATE * 0.06), 6.0) * 0.5
    s["spit"] = mix(ptoo, at(tick, 0.26, 0.35))
    s["yawn"] = triangle(sweep(220, 330, 0.7, 0.5) * (1 + 0.01 * np.sin(np.arange(int(RATE * 0.7)) / RATE * 30)), 0.7) * env(int(RATE * 0.7), 0.1, 0.2, 0.7, 0.3) * 0.7
    return s


# --- Music ---------------------------------------------------------------------------

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]


def chord(root, mode, degree):
    scale = MAJOR if mode == "major" else MINOR
    return [root + scale[(degree + k) % 7] + 12 * ((degree + k) // 7) for k in (0, 2, 4)]


def compose(spec):
    """Renders a loop: bars of chords, a bass, an arpeggio and a melody."""
    rng = random.Random(spec["seed"])
    bpm = spec["bpm"]
    beat = 60.0 / bpm
    bars = len(spec["chords"])
    total = bars * 4 * beat
    out = np.zeros(int(RATE * (total + 2.0)))
    scale = MAJOR if spec["mode"] == "major" else MINOR
    root = spec["root"]

    def place(sound, start, gain):
        i = int(start * RATE)
        out[i:i + len(sound)] += sound[:len(out) - i] * gain

    # A motif of two bars, reused with changes (A A' B A).
    motif = []
    for b in range(2):
        pattern = rng.choice(spec.get("rhythms", [[1, 1, 1, 1], [1.5, 0.5, 1, 1], [0.5, 0.5, 1, 2], [1, 0.5, 0.5, 2]]))
        motif.append(pattern)
    for bar, degree in enumerate(spec["chords"]):
        start = bar * 4 * beat
        notes = chord(root, spec["mode"], degree)
        # Bass: root on 1, fifth on 3 (triangle).
        for k, m in ((0, notes[0] - 12), (2, notes[2] - 24)):
            dur = beat * 1.8
            place(triangle(freq(m), dur) * env(int(RATE * dur), 0.005, 0.1, 0.7, 0.1), start + k * beat, spec.get("bass", 0.5))
        # Arpeggio / pad.
        step = beat / spec.get("arp_div", 2)
        for k in range(int(4 * beat / step)):
            m = notes[k % 3] + 12
            dur = step * 0.9
            place(square(freq(m), dur, 0.125) * env(int(RATE * dur), 0.002, 0.04, 0.4, 0.03), start + k * step, spec.get("arp", 0.12))
        # Drums: a soft kick and hats.
        if spec.get("drums", True):
            for k in range(4):
                if k in (0, 2):
                    kick = sine(sweep(120, 45, 0.15), 0.15) * fade(int(RATE * 0.15), 2)
                    place(kick, start + k * beat, 0.5)
                hat = noise(0.03, bar * 4 + k) * fade(int(RATE * 0.03), 3)
                place(hat, start + (k + 0.5) * beat, 0.12)
        # Melody.
        part = bar % 8
        rhythm = motif[part % 2] if part not in (4, 5) else rng.choice([[2, 1, 1], [1, 1, 2], [1, 1, 1, 1]])
        pos = 0.0
        last = notes[0] + 12
        for k, length in enumerate(rhythm):
            if rng.random() < spec.get("rest", 0.15) and k > 0:
                pos += length
                continue
            target = rng.choice(notes) + 12 if rng.random() < 0.7 else last + rng.choice([-2, -1, 1, 2])
            # Snap to the scale.
            rel = (target - root) % 12
            nearest = min(scale, key=lambda s: abs(s - rel))
            m = target - rel + nearest
            if bar == bars - 1 and k == len(rhythm) - 1:
                m = root + 12          # end on the tonic: a smooth loop
            dur = length * beat * 0.95
            voice = square(freq(m), dur, spec.get("duty", 0.25)) if spec.get("lead") != "sine" else sine(freq(m), dur)
            place(voice * env(int(RATE * dur), 0.01, 0.08, 0.55, 0.08), start + pos * beat, spec.get("melody", 0.22))
            last = m
            pos += length
    # Fold the tail onto the start, so the loop point is seamless.
    n = int(RATE * total)
    loop = out[:n].copy()
    tail = out[n:]
    loop[:len(tail)] += tail[:n]
    return loop


TRACKS = {
    "title": {"seed": 1, "bpm": 96, "root": 60, "mode": "major", "chords": [0, 4, 5, 3, 0, 4, 3, 4], "arp_div": 2, "melody": 0.2, "lead": "sine"},
    "map": {"seed": 2, "bpm": 112, "root": 62, "mode": "major", "chords": [0, 3, 4, 0, 5, 3, 4, 4], "arp_div": 2, "melody": 0.22},
    "fishing_day": {"seed": 3, "bpm": 88, "root": 65, "mode": "major", "chords": [0, 5, 3, 4, 0, 5, 1, 4], "arp_div": 2, "melody": 0.18, "lead": "sine", "drums": False, "rest": 0.3},
    "fishing_night": {"seed": 4, "bpm": 76, "root": 57, "mode": "minor", "chords": [0, 5, 3, 4, 0, 5, 6, 4], "arp_div": 1, "melody": 0.16, "lead": "sine", "drums": False, "rest": 0.4},
    "market": {"seed": 5, "bpm": 126, "root": 67, "mode": "major", "chords": [0, 3, 4, 0, 0, 3, 4, 0], "arp_div": 2, "melody": 0.22, "duty": 0.125},
}


def main():
    os.makedirs(SFX, exist_ok=True)
    for name, data in sfx_all().items():
        write_ogg(os.path.join(SFX, name + ".ogg"), data, 0.7)
        print("wrote sfx/%s.ogg (%.2f s)" % (name, len(data) / RATE))
    for name, spec in TRACKS.items():
        data = compose(spec)
        write_ogg(os.path.join(MUSIC, name + ".ogg"), data, 0.6)
        print("wrote music/%s.ogg (%.1f s loop)" % (name, len(data) / RATE))


if __name__ == "__main__":
    main()
