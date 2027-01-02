#!/usr/bin/env python3
"""Placeholder sound effects, synthesized (issue #74).

    python3 tools/sound_gen.py                      # writes game/assets/placeholder/sfx/*.ogg
    python3 tools/sound_gen.py --list               # the names, and how long each one is
    python3 tools/sound_gen.py coin bite --out DIR  # only these, into another folder

Chiptune-style, like the pixel art: square, triangle and noise voices. Every
sound is made from code and a fixed seed, so a rerun gives the same sound (not
the same bytes: ffmpeg numbers each Ogg stream at random, so git shows a rerun
as changed; write only the ones you changed). Needs numpy, and ffmpeg with
libvorbis (OGG keeps the web build small). Real recordings replace these: put
them in game/assets/sfx/ with the same names.

It runs on its own, outside this repository too (Vraki Atlas shares these
sounds, Deovandski, 2026-12-31): copy this file and give --out. The Safe
Fishing Prayer's three grooves also need game/data/prayer_beats.json (--beats);
without it they're left out, and it says so. To add a sound, give it a name in
sfx_all() from the voices below, and a line in the list of where every sound
came from, game/assets/placeholder/sfx/README.md.

It made placeholder music too, until Deovandski's own tracks (made with Suno,
issue #182) took over: those live in game/assets/music/ and
game/data/music.json, and nothing here makes music any more.
"""
import argparse
import json
import os
import random
import subprocess
import tempfile
import wave

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX = os.path.join(ROOT, "game", "assets", "placeholder", "sfx")
BEATS = os.path.join(ROOT, "game", "data", "prayer_beats.json")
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

def sfx_all(beats=BEATS):
    """Every sound by name, as samples. `beats`: prayer_beats.json, for the grooves."""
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
    # A line under strain: a tight, grainy creak that climbs.
    grain = np.zeros(int(RATE * 0.28))
    for k in range(14):
        grain += at(triangle(420 + k * 45, 0.016) * fade(int(RATE * 0.016)), k * 0.019, 0.28)
    s["creak"] = mix(grain * 0.8, square(sweep(210, 330, 0.28), 0.28, 0.1) * fade(int(RATE * 0.28), 1) * 0.25)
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
    # A record scratch (issue #255): trouble on the road stops the music.
    fwd = (noise(0.12, 41, 0.5) * 0.6 + square(sweep(300, 900, 0.12), 0.12, 0.3) * 0.4) * env(int(RATE * 0.12), 0.005, 0.03, 0.7, 0.03)
    back = (noise(0.1, 42, 0.5) * 0.6 + square(sweep(800, 250, 0.1), 0.1, 0.3) * 0.4) * env(int(RATE * 0.1), 0.005, 0.03, 0.7, 0.03)
    slide = (noise(0.4, 43, 0.7) * 0.4 + square(sweep(500, 60, 0.4), 0.4, 0.3) * 0.5) * fade(int(RATE * 0.4), 1.5)
    s["scratch"] = mix(fwd, at(back, 0.13, 0.25), at(slide, 0.26, 0.7))
    s.update(prayer_drums(beats))
    return s


# --- The Safe Fishing Prayer's beats (issue #1063) -----------------------------------------

def drum(pitch, seconds, snap=0.4, seed=1):
    """A skin drum: a tone that drops onto its pitch, and the slap of the hand."""
    n = int(RATE * seconds)
    fall = pitch * (1.0 + 0.7 * np.exp(-t_axis(seconds) * 38))
    # The octave is for phones, whose speakers lose the lowest notes.
    body = (sine(fall, seconds) + 0.4 * sine(fall * 2.0, seconds) + 0.25 * sine(fall * 1.59, seconds)) * np.exp(-t_axis(seconds) * 4.5 / seconds)
    slap = noise(0.03, seed, 0.35) * fade(int(RATE * 0.03), 2) * snap
    out = mix(body, slap) * np.minimum(np.arange(n) / 40.0, 1.0)
    return out * np.minimum((n - np.arange(n)) / 200.0, 1.0)


def many(pitch, seconds, seed):
    """The village's: several drums, never quite together or quite in tune."""
    rng = random.Random(seed)
    out = np.zeros(int(RATE * (seconds + 0.03)))
    for k in range(4):
        out += at(drum(pitch * rng.uniform(0.97, 1.03), seconds, 0.3, seed + k) * rng.uniform(0.7, 1.0),
                  0.0 if k == 0 else rng.uniform(0.002, 0.018), seconds + 0.03)
    return out


def groove(beat):
    """One bar under the notes, from the beat's 'back' (prayer_beats.json)."""
    step = 60.0 / beat["bpm"] / 4.0
    total = step * 16
    back = beat["back"]
    parts = {
        "low": drum(72, min(0.5, step * 4), 0.15, 3) * 0.9,
        "rim": (square(1650, 0.03, 0.3) * 0.5 + noise(0.03, 5) * 0.5) * fade(int(RATE * 0.03), 3) * 0.45,
        "clap": sum(at(noise(0.09, 60 + k, 0.2) * fade(int(RATE * 0.09), 3), k * 0.011, 0.13) for k in range(3)) * 0.5,
        "shaker": noise(0.05, 8) * env(int(RATE * 0.05), 0.012, 0.01, 0.6, 0.025) * 0.22,
    }
    out = np.zeros(int(RATE * total))
    for name, sound in parts.items():
        for i, c in enumerate(back.get(name, "")):
            if c in "xX":
                out += at(sound * (1.0 if c == "X" else 0.6), i * step, total)
    if back.get("sea"):
        u = t_axis(total) / total
        out += (noise(total, 19, 0.9) * np.sin(np.pi * u) ** 2 * 0.16)[:len(out)]
    return out * np.minimum((len(out) - np.arange(len(out))) / 200.0, 1.0)


def prayer_drums(path):
    s = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            s = {b["groove"]: groove(b) for b in json.load(f)["beats"]}
    s["village_low"] = many(108, 0.42, 11)
    s["village_high"] = many(182, 0.3, 21)
    s["drum_low"] = drum(160, 0.3, 0.7, 31)
    s["drum_high"] = drum(272, 0.22, 0.9, 32)
    return s


# --- Writing them -------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description="Makes the game's sound effects.")
    ap.add_argument("names", nargs="*", help="only these sounds (all of them when left out)")
    ap.add_argument("--out", help="the folder to write to (the game's own when left out)")
    ap.add_argument("--beats", default=BEATS, help="prayer_beats.json, for the prayer's grooves")
    ap.add_argument("--list", action="store_true", help="print the names and lengths, write nothing")
    args = ap.parse_args()
    if not os.path.exists(args.beats):
        print("no %s: the prayer's grooves are left out" % args.beats)
    sounds = sfx_all(args.beats)
    unknown = [n for n in args.names if n not in sounds]
    if unknown:
        ap.error("no such sound: %s (see --list)" % ", ".join(unknown))
    # A copy of this file outside the game has no folder of its own to write to.
    if not args.list and args.out is None and not os.path.isdir(SFX):
        ap.error("the game's sound folder isn't here: say where to write with --out")
    out = args.out or SFX
    for name in args.names or sounds:
        seconds = len(sounds[name]) / RATE
        if args.list:
            print("%-14s %.2f s" % (name, seconds))
            continue
        write_ogg(os.path.join(out, name + ".ogg"), sounds[name], 0.7)
        print("wrote %s.ogg (%.2f s)" % (name, seconds))


if __name__ == "__main__":
    main()
