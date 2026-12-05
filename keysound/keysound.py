#!/usr/bin/env python3
"""
keysound : typing sounds that follow the theme (KEY_SOUND= in theme/themes/*.conf;
           packs made by make-packs.py), or a fixed Mechvibes pack (Cherry MX Red).

How it works
  1. Cuts the Mechvibes sound pack (one long .ogg + per-key timings) into
     a press clip and a release clip for every key.
  2. Uploads the clips into PipeWire's sample cache once (pactl upload-sample),
     so playing one is a ~5 ms `pactl play-sample` with no file decoding.
  3. Reads key events straight from /dev/input (you're in the `input` group;
     works on Wayland, unlike X11 key hooks) and plays press/release clips.
     Key *codes* are only mapped to clips: nothing is logged or stored.

Volume:   its own "Key Sounds" stream: control center VOL ▾, pavucontrol,
          or keysound.sh volume [+5|-5|0-150]
Control:  keysound.sh toggle | on | off | restart
          (SIGUSR1 = mute toggle, SIGUSR2 = re-read keysound.conf)
Settings: ~/.config/keysound/keysound.conf  (PACK=theme | <pack folder>, VOLUME)
"""
import json, os, signal, subprocess, sys, time, wave, selectors
from pathlib import Path

import numpy as np
import evdev
from evdev import ecodes

HOME = Path.home()
CONF = HOME / ".config/keysound/keysound.conf"
PACKS = HOME / ".local/share/keysound"
THEME_SH = HOME / ".config/theme/out/colors.sh"
STATE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "keysound.muted"
RATE = 44100


def settings():
    s = {"PACK": "theme", "VOLUME": "0.6"}
    if CONF.exists():
        for line in CONF.read_text().splitlines():
            line = line.split("#", 1)[0].strip()
            if "=" in line:
                k, v = line.split("=", 1)
                s[k.strip()] = v.strip().strip('"')
    pack = s["PACK"]
    if pack == "theme":                         # follow the active theme (KEY_SOUND= in theme/themes/*.conf)
        pack = "cherrymx-red-abs"
        if THEME_SH.exists():
            for line in THEME_SH.read_text().splitlines():
                if line.startswith("C_KEY_SOUND="):
                    pack = line.split("=", 1)[1].strip().strip("'\"") or pack
    if not (PACKS / pack / "config.json").exists():
        pack = "cherrymx-red-abs"
    return pack, max(0.0, min(float(s["VOLUME"]), 2.0))


# evdev KEY_* name -> Mechvibes (browser KeyboardEvent.code) name
SPECIAL = {
    "ESC": "Escape", "GRAVE": "Backquote", "MINUS": "Minus", "EQUAL": "Equal",
    "BACKSPACE": "Backspace", "TAB": "Tab", "LEFTBRACE": "BracketLeft",
    "RIGHTBRACE": "BracketRight", "BACKSLASH": "Backslash", "CAPSLOCK": "CapsLock",
    "SEMICOLON": "Semicolon", "APOSTROPHE": "Quote", "ENTER": "Enter",
    "LEFTSHIFT": "ShiftLeft", "RIGHTSHIFT": "ShiftRight", "COMMA": "Comma",
    "DOT": "Period", "SLASH": "Slash", "LEFTCTRL": "ControlLeft",
    "RIGHTCTRL": "ControlRight", "LEFTMETA": "MetaLeft", "RIGHTMETA": "MetaRight",
    "LEFTALT": "AltLeft", "RIGHTALT": "AltRight", "SPACE": "Space",
    "COMPOSE": "ContextMenu", "UP": "ArrowUp", "DOWN": "ArrowDown",
    "LEFT": "ArrowLeft", "RIGHT": "ArrowRight", "INSERT": "Insert",
    "DELETE": "Delete", "HOME": "Home", "END": "End", "PAGEUP": "PageUp",
    "PAGEDOWN": "PageDown", "SYSRQ": "PrintScreen", "SCROLLLOCK": "ScrollLock",
    "PAUSE": "Pause", "NUMLOCK": "NumLock", "KPPLUS": "NumpadAdd",
    "KPMINUS": "NumpadSubtract", "KPASTERISK": "NumpadMultiply",
    "KPSLASH": "NumpadDivide", "KPDOT": "NumpadDecimal", "KPENTER": "NumpadEnter",
}


def key_name(code):
    n = ecodes.KEY.get(code)
    if isinstance(n, list):
        n = n[0]
    if not n or not n.startswith("KEY_"):
        return None
    n = n[4:]
    if len(n) == 1 and n.isalpha():
        return "Key" + n
    if len(n) == 1 and n.isdigit():
        return "Digit" + n
    if n.startswith("KP") and n[2:].isdigit():
        return "Numpad" + n[2:]
    if n.startswith("F") and n[1:].isdigit():
        return n
    return SPECIAL.get(n)


_PCM = {}


def build_clips(pack, volume):
    """Slice the pack per key at `volume`, write wavs to tmpfs. Returns (dir, names)."""
    pdir = PACKS / pack
    cfg = json.loads((pdir / "config.json").read_text())
    defs = cfg["definitions"]
    if pack not in _PCM:                        # decode the .ogg only once per run
        raw = subprocess.run(
            ["ffmpeg", "-v", "error", "-i", str(pdir / cfg["audio_file"]),
             "-f", "s16le", "-ac", "2", "-ar", str(RATE), "-"],
            check=True, capture_output=True).stdout
        _PCM[pack] = np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float32)
    pcm = _PCM[pack]
    out = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "keysound-clips"
    out.mkdir(exist_ok=True)
    for name, d in defs.items():
        for tag, (a, b) in zip(("d", "u"), d["timing"]):
            seg = pcm[int(a * RATE / 1000):int(b * RATE / 1000)] * volume
            fade = min(len(seg), 64)            # tiny fade-out: no click at the cut
            if fade:
                seg[-fade:] *= np.linspace(1, 0, fade)[:, None]
            with wave.open(str(out / f"{name}_{tag}.wav"), "wb") as w:
                w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
                w.writeframes(np.clip(seg, -32768, 32767).astype(np.int16).tobytes())
    return out, list(defs)


def upload(clipdir, names):
    jobs = [(n, tag) for n in names for tag in ("d", "u")]
    for i in range(0, len(jobs), 24):           # 24 at a time: quick theme switches
        procs = [subprocess.Popen(["pactl", "upload-sample", str(clipdir / f"{n}_{tag}.wav"), f"ks_{n}_{tag}"],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for n, tag in jobs[i:i + 24]]
        for pr in procs:
            pr.wait()


def samples_loaded():
    r = subprocess.run(["pactl", "list", "samples", "short"], capture_output=True, text=True)
    return "ks_Space_d" in r.stdout


SINK = "keysound"


def ensure_sink(proc):
    """A virtual 'Key Sounds' sink looped to the speakers. Its playback stream shows up
    as an app in every volume mixer (swaync VOL ▾, pavucontrol), so the key volume has
    its own slider, and WirePlumber remembers the level."""
    r = subprocess.run(["pactl", "list", "sinks", "short"], capture_output=True, text=True)
    if any(l.split("\t")[1:2] == [SINK] for l in r.stdout.splitlines()):
        return proc
    if proc:
        proc.kill()
    proc = subprocess.Popen(
        ["pw-loopback", "-n", "keysound",
         "--capture-props", f'media.class=Audio/Sink node.name={SINK} node.description="Key Sounds" audio.position=[FL FR] priority.session=1 priority.driver=1',
         "--playback-props", 'node.name=keysound.out media.name="Key Sounds" application.name="Key Sounds" '
                             'node.description="Key Sounds" audio.position=[FL FR]'],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(0.5)
    return proc


def keyboards():
    devs = []
    for path in evdev.list_devices():
        try:
            d = evdev.InputDevice(path)
            keys = d.capabilities().get(ecodes.EV_KEY, [])
            if ecodes.KEY_A in keys and ecodes.KEY_SPACE in keys:
                devs.append(d)
            else:
                d.close()
        except OSError:
            pass
    return devs


def main():
    pack, volume = settings()
    clipdir, names = build_clips(pack, volume)
    known = set(names)
    upload(clipdir, names)
    loop = ensure_sink(None)
    def bye(*_):
        loop.kill(); sys.exit(0)
    signal.signal(signal.SIGTERM, bye)
    signal.signal(signal.SIGINT, bye)
    signal.signal(signal.SIGCHLD, signal.SIG_IGN)          # auto-reap pactl children
    signal.signal(signal.SIGUSR1, lambda *_: STATE.unlink() if STATE.exists() else STATE.touch())
    reload_at = [0.0]                                       # SIGUSR2 = settings changed
    signal.signal(signal.SIGUSR2, lambda *_: reload_at.__setitem__(0, time.monotonic() + 0.35))

    sel = selectors.DefaultSelector()
    open_paths = set()
    last_scan = last_check = 0.0
    while True:
        now = time.monotonic()
        if now - last_scan > 3:                             # pick up plugged-in keyboards
            last_scan = now
            for d in keyboards():
                if d.path in open_paths:
                    d.close(); continue
                sel.register(d, selectors.EVENT_READ); open_paths.add(d.path)
        if reload_at[0] and now >= reload_at[0]:            # new volume/pack from keysound.conf
            reload_at[0] = 0.0
            pack, volume = settings()
            clipdir, names = build_clips(pack, volume)
            known = set(names)
            upload(clipdir, names)
        if now - last_check > 30:                           # PipeWire restarted? re-upload
            last_check = now
            if not samples_loaded():
                upload(clipdir, names)
            loop = ensure_sink(loop)
        for key, _ in sel.select(timeout=0.1 if reload_at[0] else 1):
            dev = key.fileobj
            try:
                events = list(dev.read())
            except OSError:                                 # unplugged
                sel.unregister(dev); open_paths.discard(dev.path); dev.close()
                continue
            if STATE.exists():
                continue
            for ev in events:
                if ev.type != ecodes.EV_KEY or ev.value == 2:   # 2 = auto-repeat
                    continue
                n = key_name(ev.code)
                n = n if n in known else "KeyJ"             # unknown keys get a generic click
                subprocess.Popen(["pactl", "play-sample", f"ks_{n}_{'d' if ev.value else 'u'}", SINK],
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
