#!/usr/bin/env python3
"""
make-packs.py : synthesize one key-sound pack per theme (no samples, pure math).

Writes Mechvibes-style packs that keysound.py already understands:
    ~/.local/share/keysound/theme-<style>/{config.json, sound.wav}
(one long wav + per-key [press, release] timings in ms).

    theme-cyber      data ticks: bit-crushed chirps, glitchy backspace, 2-tone Enter
    theme-sakura     soft bubble pops, a little wind chime on Enter
    theme-blackhole  deep muted thocks that sink into a dark tail, sub "whomp" space
    theme-winter     glassy ice-crystal tinks, crunchy-snow space, crystal chime Enter
    theme-console    8-bit square-wave blips (pitch follows the keyboard row),
                     jump-sound space, coin Enter, power-down backspace

Every key gets its own slightly different clip (pitch and stereo position follow
where the key sits on the keyboard), so fast typing doesn't sound like a machine gun.

Usage: make-packs.py [style ...]      (no args = all)
"""
import json, sys, wave, zlib
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path.home() / ".local/share/keysound"
rng = np.random.default_rng(7)

# ── key layout: name -> (row 0..5, column 0..1) ──────────────────────────
ROWS = ["Backquote Digit1 Digit2 Digit3 Digit4 Digit5 Digit6 Digit7 Digit8 Digit9 Digit0 Minus Equal Backspace",
        "Tab KeyQ KeyW KeyE KeyR KeyT KeyY KeyU KeyI KeyO KeyP BracketLeft BracketRight Backslash",
        "CapsLock KeyA KeyS KeyD KeyF KeyG KeyH KeyJ KeyK KeyL Semicolon Quote Enter",
        "ShiftLeft KeyZ KeyX KeyC KeyV KeyB KeyN KeyM Comma Period Slash ShiftRight",
        "ControlLeft MetaLeft AltLeft Space AltRight MetaRight ContextMenu ControlRight"]
POS = {}
for r, row in enumerate(ROWS):
    names = row.split()
    for c, n in enumerate(names):
        POS[n] = (r + 1, c / (len(names) - 1))
for i in range(1, 13):
    POS[f"F{i}"] = (0, (i + 0.5) / 14)
POS["Escape"] = (0, 0.0)
for n in "PrintScreen ScrollLock Pause Insert Home PageUp Delete End PageDown".split():
    POS[n] = (1, 0.92)
for n in "ArrowUp ArrowDown ArrowLeft ArrowRight".split():
    POS[n] = (5, 0.92)
for n in ("NumLock NumpadDivide NumpadMultiply NumpadSubtract NumpadAdd NumpadEnter NumpadDecimal".split()
          + [f"Numpad{i}" for i in range(10)]):
    POS[n] = (3, 1.0)

MODS = {"ShiftLeft", "ShiftRight", "ControlLeft", "ControlRight", "AltLeft", "AltRight",
        "MetaLeft", "MetaRight", "CapsLock", "Tab", "Escape", "ContextMenu", "NumLock"}


def kind(name):
    if name == "Space": return "space"
    if name in ("Enter", "NumpadEnter"): return "enter"
    if name in ("Backspace", "Delete"): return "back"
    if name in MODS: return "mod"
    return "key"


def jitter(name, amt):
    """Stable per-key random in [-amt, amt]: same key always sounds the same."""
    return ((zlib.crc32(name.encode()) % 1000) / 999 * 2 - 1) * amt


# ── synth helpers ─────────────────────────────────────────────────────────
def t(ms): return np.arange(int(RATE * ms / 1000)) / RATE


def env(n, attack_ms, decay_ms):
    x = np.arange(n) / RATE * 1000
    a = np.clip(x / max(attack_ms, 0.01), 0, 1)
    return a * np.exp(-np.maximum(x - attack_ms, 0) / max(decay_ms, 0.01))


def sweep(f0, f1, ms, curve=1.0):
    """Sine whose pitch glides f0 -> f1 (exponential-ish)."""
    tt = t(ms); k = (tt / tt[-1]) ** curve
    f = f0 * (f1 / f0) ** k
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def square(f, ms, duty=0.5):
    ph = (np.arange(int(RATE * ms / 1000)) * f / RATE) % 1
    return np.where(ph < duty, 1.0, -1.0)


def noise(ms): return rng.standard_normal(int(RATE * ms / 1000))


def band(x, lo=0, hi=RATE / 2, soft=1.5):
    """FFT band-pass with smooth edges (no scipy needed)."""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / RATE)
    g = np.ones_like(f)
    if lo > 0: g *= 1 / (1 + (lo / np.maximum(f, 1)) ** (2 * soft))
    if hi < RATE / 2: g *= 1 / (1 + (f / hi) ** (2 * soft))
    return np.fft.irfft(X * g, len(x))


def bell(f, ms, ratios=(1, 2.76, 5.40, 8.93), decay=40):
    """Inharmonic struck-glass partials: higher partials die faster."""
    tt = t(ms); out = np.zeros_like(tt)
    for i, r in enumerate(ratios):
        out += np.sin(2 * np.pi * f * r * tt) * np.exp(-tt * 1000 / (decay / (1 + i * 0.8))) / (1 + i)
    return out


def mix(*parts):
    n = max(len(p) for p in parts); out = np.zeros(n)
    for p in parts: out[:len(p)] += p
    return out


def at(x, ms):
    """Delay a sound by ms."""
    return np.concatenate([np.zeros(int(RATE * ms / 1000)), x])


def crush(x, bits=5, hold=3):
    x = np.repeat(x[::hold], hold)[:len(x)]
    q = 2 ** (bits - 1)
    return np.round(x * q) / q


def fit(x, peak):
    """Normalize to a peak (int16 units), fade the tail so the cut never clicks."""
    m = np.abs(x).max() or 1
    x = x / m * peak
    f = min(len(x), 96)
    x[-f:] *= np.linspace(1, 0, f)
    return x


# Pentatonic scales, used to give each key row/column a musical pitch
PENTA = [0, 2, 4, 7, 9]
def note(base, step):
    return base * 2 ** ((12 * (step // 5) + PENTA[step % 5]) / 12)


# ── the five voices: (name, row, col) -> (press, release) ────────────────
def cyber(name, row, col):
    k = kind(name); j = jitter(name, 0.06)
    if k == "space":
        d = mix(sweep(900, 260, 45) * env(len(t(45)), 0.3, 14), band(noise(10), 2000) * env(len(t(10)), 0.1, 1.5) * 0.6)
    elif k == "enter":       # "ACK": two rising blips
        b = lambda f: sweep(f, f * 1.05, 22) * env(len(t(22)), 0.2, 9)
        d = mix(b(1500), at(b(2250), 38))
    elif k == "back":        # glitchy falling stutter
        d = mix(*[at(sweep(2400 - i * 500, 1500 - i * 350, 10) * env(len(t(10)), 0.1, 3), i * 13) for i in range(3)])
    elif k == "mod":
        d = band(noise(14), 600, 3000) * env(len(t(14)), 0.1, 3)
    else:
        f = 2000 * (1 + j) * (1.12 - row * 0.05)
        d = mix(sweep(f, f * 0.55, 18, 0.6) * env(len(t(18)), 0.15, 5),
                band(noise(6), 4000) * env(len(t(6)), 0.05, 0.8) * 0.8)
    d = crush(d / np.abs(d).max(), bits=5, hold=3)
    u = crush(band(noise(8), 3000) * env(len(t(8)), 0.05, 1.2), bits=4, hold=4)
    return fit(d, 5500 if k in ("key", "mod") else 7000), fit(u, 1500)


def sakura(name, row, col):
    k = kind(name); j = jitter(name, 0.08)
    pop = lambda f, ms=28: sweep(f * 0.7, f * 1.35, ms, 0.5) * env(len(t(ms)), 1.2, ms / 4)
    soft = lambda ms=20: band(noise(ms), 150, 1400) * env(len(t(ms)), 0.8, 4)
    if k == "space":
        d = mix(pop(330, 45), soft(40) * 0.7)
    elif k == "enter":       # bubble + a tiny wind chime (pentatonic, 3 notes)
        d = mix(pop(620), *[at(bell(note(1046, s), 380, (1, 2.0, 3.0, 4.2), 130) * 0.5, 30 + i * 55)
                            for i, s in enumerate((4, 2, 7))])
    elif k == "back":
        d = mix(sweep(900, 520, 40, 0.7) * env(len(t(40)), 1, 10), soft(25) * 0.5)
    elif k == "mod":
        d = mix(pop(420, 24) * 0.7, soft(18))
    else:
        d = mix(pop(note(500, int(col * 6)) * (1 + j), 30), soft(16) * 0.5)
    u = sweep(700 * (1 + j), 900, 12) * env(len(t(12)), 0.6, 2.5)
    return fit(d, 6000 if k != "enter" else 7000), fit(u, 900)


def blackhole(name, row, col):
    k = kind(name); j = jitter(name, 0.07)
    def thock(f, ms=60, tail=180):
        body = sweep(f * 1.8, f, ms, 0.3) * env(len(t(ms)), 0.3, ms / 4)
        click = band(noise(8), 300, 2500) * env(len(t(8)), 0.1, 1.2) * 0.6
        dark = band(noise(tail), 40, 500) * env(len(t(tail)), 6, tail / 3.5) * 0.25   # the "swallowed" tail
        return mix(body, click, dark)
    if k == "space":
        d = mix(thock(58, 110, 320), sweep(110, 40, 180, 0.4) * env(len(t(180)), 4, 60) * 0.6)
    elif k == "enter":       # a sinking ping: falls toward the event horizon
        d = mix(thock(90), at(sweep(880, 140, 420, 0.35) * env(len(t(420)), 2, 120) * 0.35, 10))
    elif k == "back":        # pulled backwards: reversed swell
        sw = band(noise(70), 60, 700) * np.linspace(0, 1, len(t(70))) ** 2
        d = mix(sw * 0.6, at(thock(80, 40, 90), 62))
    elif k == "mod":
        d = thock(70, 40, 100)
    else:
        d = thock(120 * (1 + j) * (1.15 - row * 0.06))
    u = band(noise(30), 80, 900) * env(len(t(30)), 0.5, 6)
    return fit(d, 8000 if k in ("key", "mod") else 10000), fit(u, 1400)


def winter(name, row, col):
    k = kind(name); j = jitter(name, 0.05)
    crunch = lambda ms: band(noise(ms), 1800, 9000) * env(len(t(ms)), 0.2, ms / 5) * (0.5 + 0.5 * (rng.random(len(t(ms))) > 0.7))
    if k == "space":         # a footstep in fresh snow
        d = mix(crunch(70), band(noise(60), 200, 1200) * env(len(t(60)), 2, 14) * 0.5)
    elif k == "enter":       # crystal chime
        d = mix(bell(2093, 600, decay=220), at(bell(3136, 520, decay=180) * 0.6, 45), crunch(15) * 0.3)
    elif k == "back":        # ice cracking backwards: two falling tinks
        d = mix(bell(3520, 90, decay=25), at(bell(2637, 110, decay=30) * 0.8, 32))
    elif k == "mod":
        d = mix(crunch(25), bell(1760, 60, decay=15) * 0.4)
    else:
        f = note(2093, int(col * 7) % 10) * (1 + j) * (1.0 - row * 0.04)
        d = mix(bell(f, 120, decay=32), crunch(10) * 0.35)
    u = bell(4200 * (1 + j), 25, decay=6) * 0.5
    return fit(d, 6500 if k != "enter" else 7000), fit(u, 900)


def console(name, row, col):
    k = kind(name)
    def blip(f, ms, duty=0.25, steps=4):
        x = square(f, ms, duty)
        e = np.repeat(np.linspace(1, 0.15, steps), int(np.ceil(len(x) / steps)))[:len(x)]   # stepped NES-style decay
        return x * e
    def lfsr(ms):                   # 2A03-ish noise channel
        n = int(RATE * ms / 1000); hold = 6
        v = np.sign(rng.standard_normal(n // hold + 1))
        return np.repeat(v, hold)[:n] * np.linspace(1, 0, n)
    if k == "space":                # jump!
        tt = t(90); f = 260 * 2 ** (tt / tt[-1] * 1.6)
        ph = np.cumsum(f) / RATE % 1
        d = np.where(ph < 0.5, 1.0, -1.0) * np.repeat(np.linspace(1, 0.2, 6), int(np.ceil(len(tt) / 6)))[:len(tt)]
    elif k == "enter":              # coin: B5 then E6
        d = mix(blip(988, 60, 0.5, 2), at(blip(1319, 200, 0.5, 6), 60))
    elif k == "back":               # power-down
        d = mix(*[at(blip(note(523, 6 - i * 2), 30, 0.125, 3), i * 30) for i in range(3)])
    elif k == "mod":
        d = lfsr(28)
    else:
        d = blip(note(523, (5 - row) * 2 + int(col * 4)), 38)
    u = np.zeros(int(RATE * 0.004))   # chiptunes don't make a release sound
    return fit(d, 2600 if k in ("key", "mod") else 3000), u   # square waves sound loud: keep them low


VOICES = {"cyber": cyber, "sakura": sakura, "blackhole": blackhole, "winter": winter, "console": console}
NICE = {"cyber": "Cyber Machine: data ticks", "sakura": "Sakura Dream: bubble pops",
        "blackhole": "Black Hole: deep void thocks", "winter": "Winter Frost: ice crystals",
        "console": "Mint Console: 8-bit blips"}


def build(style):
    voice = VOICES[style]
    out = OUT / f"theme-{style}"; out.mkdir(parents=True, exist_ok=True)
    chunks, defs, pos_ms = [], {}, 0.0
    gap = np.zeros((int(RATE * 0.01), 2))
    for name, (row, col) in POS.items():
        pan = (col - 0.5) * 0.7                       # left keys a bit left, right keys a bit right
        timing = []
        for clip in voice(name, row, col):
            st = np.stack([clip * (1 - max(pan, 0)), clip * (1 + min(pan, 0))], axis=1)
            start = pos_ms; chunks.append(st); pos_ms += len(st) / RATE * 1000
            timing.append([round(start, 3), round(pos_ms, 3)])
            chunks.append(gap); pos_ms += len(gap) / RATE * 1000
        defs[name] = {"timing": timing}
    pcm = np.clip(np.concatenate(chunks), -32768, 32767).astype(np.int16)
    with wave.open(str(out / "sound.wav"), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm.tobytes())
    (out / "config.json").write_text(json.dumps({
        "id": f"theme-{style}", "name": NICE[style], "author": "make-packs.py",
        "audio_file": "sound.wav", "definition_method": "single", "config_version": "2",
        "definitions": defs}, indent=1))
    print(f"[keysound] {out}  ({len(defs)} keys, {pcm.shape[0] / RATE:.1f}s)")


if __name__ == "__main__":
    for s in sys.argv[1:] or VOICES:
        build(s)
