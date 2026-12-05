#!/usr/bin/env python3
"""
make-cursors.py : generate bespoke dual Hyprcursor + Xcursor pointer themes
from ~/.config/theme/themes/<theme>.conf (or active palette.conf).

Each theme gets a completely different pointer silhouette & personality:
  cyber      CYBER MACHINE : sharp angular mecha-HUD blade (neon cyan + magenta)
  sakura     SAKURA DREAM  : plump rounded pastel pearl arrow + sakura blossom charm
  blackhole  BLACK HOLE    : sculpted cosmic crescent spear + accretion singularity orb
  winter     WINTER FROST  : crystalline six-armed snowflake (hotspot at its center)
  console    MINT CONSOLE  : chunky toy-plastic mint arrow + yellow D-pad charm

Usage:
  make-cursors.py                  # build active theme (skips if palette hash unchanged)
  make-cursors.py --force          # force rebuild active theme
  make-cursors.py --all [--force]  # build every theme in theme/themes/*.conf
  make-cursors.py --preview /tmp/cursors-preview.png  # render visual preview sheet
"""
import argparse
import hashlib
import io
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

HOME = Path.home()
THEME_DIR = HOME / ".config/theme"
ICONS_DIR = HOME / ".local/share/icons"
XCURSOR_SIZES = (24, 28, 32, 48)
ANIM_FRAMES = 8
ANIM_DELAY_MS = 90

# Canonical cursor name -> X11 / Wayland / GTK / Qt / Hyprcursor aliases
ALIASES = {
    "default": [
        "left_ptr", "arrow", "top_left_arrow", "right_ptr",
    ],
    "pointer": [
        "hand2", "hand1", "pointing_hand", "link", "e29285e634086352946a0e7090d73106",
        "9d800788f1b08800ae810202380a0822",
    ],
    "text": [
        "xterm", "ibeam", "vertical-text",
    ],
    "crosshair": [
        "cross", "tcross", "plus", "cell", "cross_reverse", "diamond_cross",
    ],
    "move": [
        "fleur", "all-scroll", "size_all", "dnd-move",
    ],
    "grab": [
        "openhand", "hand",
    ],
    "grabbing": [
        "closedhand", "dnd-none", "4498f0e0c1937ffe01fd06f973665830",
    ],
    "wait": [
        "watch", "clock",
    ],
    "progress": [
        "left_ptr_watch", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd",
        "3ecb610c1bf2410f44200f48c40d3599",
    ],
    "not-allowed": [
        "crossed_circle", "no-drop", "forbidden", "circle", "pirate",
        "03b6e0fcb3499374a867c041f52298f0",
    ],
    "ns-resize": [
        "sb_v_double_arrow", "v_double_arrow", "row-resize", "n-resize", "s-resize",
        "top_side", "bottom_side", "size_ver", "double_arrow", "split_v",
    ],
    "ew-resize": [
        "sb_h_double_arrow", "h_double_arrow", "col-resize", "e-resize", "w-resize",
        "left_side", "right_side", "size_hor", "split_h",
    ],
    "nwse-resize": [
        "bd_double_arrow", "nw-resize", "se-resize", "top_left_corner",
        "bottom_right_corner", "size_fdiag", "c7088f0f3e6c8088236ef8e1e3e70000",
    ],
    "nesw-resize": [
        "fd_double_arrow", "ne-resize", "sw-resize", "top_right_corner",
        "bottom_left_corner", "size_bdiag", "fcf1c3c7cd4491d801f1e1c78f100000",
    ],
    "help": [
        "question_arrow", "whats_this", "left_ptr_help", "d9ce0ab605698f320427677b458ad60b",
    ],
    "copy": [
        "dnd-copy", "alias", "dnd-link", "1081e37283d90000800003c07f3ef6bf",
    ],
}


def parse_conf(path: Path) -> dict:
    data = {}
    for line in path.read_text().splitlines():
        s = line.strip()
        if not s or s.startswith("#") or "=" not in s:
            continue
        k, v = s.split("=", 1)
        # drop inline "  # comment" without eating leading "#rrggbb"
        if " #" in v:
            v = v.split(" #", 1)[0]
        elif "\t#" in v:
            v = v.split("\t#", 1)[0]
        data[k.strip()] = v.strip()
    return data


def svg_wrap(body: str, defs: str = "") -> str:
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">\n'
        f"<defs>\n{defs}\n</defs>\n"
        f"{body}\n"
        "</svg>\n"
    )


def sakura_flower(cx: float, cy: float, r: float, fill: str, stroke: str, center: str, rot: float = 0.0) -> str:
    petals = []
    for i in range(5):
        a = rot + i * 72.0
        petals.append(
            f'<ellipse cx="0" cy="{-r * 0.62:.2f}" rx="{r * 0.44:.2f}" ry="{r * 0.62:.2f}" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="1.4" transform="rotate({a:.1f})"/>'
        )
    petals.append(f'<circle cx="0" cy="0" r="{r * 0.28:.2f}" fill="{center}"/>')
    return f'<g transform="translate({cx:.2f},{cy:.2f})">{"".join(petals)}</g>'


# ══════════════════════════════════════════════════════════════════════
#  SVG GENERATORS PER STYLE
# ══════════════════════════════════════════════════════════════════════

def snowflake(cx: float, cy: float, r: float, stroke: str, width: float, rot: float = 0.0) -> str:
    """Six-armed crystal snowflake: main spokes, two V-branches per arm, diamond tips."""
    arm = (
        f"M 0,0 L 0,{-r:.2f} "
        f"M 0,{-r * 0.42:.2f} L {-r * 0.27:.2f},{-r * 0.62:.2f} "
        f"M 0,{-r * 0.42:.2f} L {r * 0.27:.2f},{-r * 0.62:.2f} "
        f"M 0,{-r * 0.70:.2f} L {-r * 0.18:.2f},{-r * 0.86:.2f} "
        f"M 0,{-r * 0.70:.2f} L {r * 0.18:.2f},{-r * 0.86:.2f}"
    )
    arms = "".join(f'<path d="{arm}" transform="rotate({rot + i * 60:.1f})"/>' for i in range(6))
    return (
        f'<g transform="translate({cx:.2f},{cy:.2f})" fill="none" stroke="{stroke}" '
        f'stroke-width="{width:.2f}" stroke-linecap="round" stroke-linejoin="round">{arms}</g>'
    )


def winter_flake(cx: float, cy: float, r: float, ice: str, bg: str, core: str, rot: float = 0.0, w: float = 3.0) -> str:
    """Outlined snowflake (dark rim for contrast on white apps) + hexagonal ice core."""
    hexagon = " ".join(
        f"{math.cos(math.radians(rot + 30 + i * 60)) * r * 0.2:.2f},{math.sin(math.radians(rot + 30 + i * 60)) * r * 0.2:.2f}"
        for i in range(6)
    )
    return (
        snowflake(cx, cy, r, bg, w + 3.0, rot)
        + snowflake(cx, cy, r, ice, w, rot)
        + f'<polygon points="{hexagon}" transform="translate({cx:.2f},{cy:.2f})" '
        f'fill="{core}" stroke="{bg}" stroke-width="1.4"/>'
    )


def build_winter_svgs(p: dict) -> dict:
    """WINTER FROST: every cursor is built around a crystalline snowflake."""
    bg = p.get("BG", "#0a1120")
    fg = p.get("FG", "#eaf4ff")
    pri = p.get("PRIMARY", "#8fd8ff")
    sec = p.get("SECONDARY", "#7ff0d6")
    ok = p.get("OK", "#a6eec0")
    crit = p.get("CRIT", "#ff7a98")
    info = p.get("INFO", "#b3a4ff")

    shadow = (
        '<filter id="sh" x="-25%" y="-25%" width="150%" height="150%">'
        '<feDropShadow dx="0" dy="1.6" stdDeviation="1.5" flood-color="#000000" flood-opacity="0.65"/>'
        "</filter>"
    )
    # gradient in user space: works on zero-width strokes (vertical spokes)
    ice_def = (
        '<linearGradient id="ice" gradientUnits="userSpaceOnUse" x1="6" y1="6" x2="58" y2="58">'
        f'<stop offset="0%" stop-color="{fg}"/>'
        f'<stop offset="50%" stop-color="{pri}"/>'
        f'<stop offset="100%" stop-color="{sec}"/>'
        "</linearGradient>"
        '<linearGradient id="aur" gradientUnits="userSpaceOnUse" x1="6" y1="6" x2="58" y2="58">'
        f'<stop offset="0%" stop-color="{sec}"/>'
        f'<stop offset="100%" stop-color="{info}"/>'
        "</linearGradient>"
    )
    defs = shadow + ice_def

    def wrap(inner: str) -> str:
        return svg_wrap(f'<g filter="url(#sh)">{inner}</g>', defs)

    # 1. default: the snowflake itself, hotspot = its bright center
    default = wrap(winter_flake(32, 32, 24, "url(#ice)", bg, fg))

    # 2. pointer (links): aurora-teal flake inside a frosty halo ring
    pointer = wrap(
        f'<circle cx="32" cy="32" r="27" fill="none" stroke="{bg}" stroke-width="4.6"/>'
        f'<circle cx="32" cy="32" r="27" fill="none" stroke="url(#aur)" stroke-width="2.0" stroke-dasharray="5 3.4"/>'
        + winter_flake(32, 32, 21, "url(#aur)", bg, fg, rot=30)
    )

    # 3. text: icicle I-beam with a tiny flake in the middle
    text = wrap(
        f'<path d="M 23,11 Q 32,15 41,11 M 23,53 Q 32,49 41,53 M 32,13 L 32,51" '
        f'fill="none" stroke="{bg}" stroke-width="6.2" stroke-linecap="round"/>'
        f'<path d="M 23,11 Q 32,15 41,11 M 23,53 Q 32,49 41,53 M 32,13 L 32,51" '
        f'fill="none" stroke="url(#ice)" stroke-width="2.8" stroke-linecap="round"/>'
        + snowflake(32, 32, 6.5, bg, 3.6) + snowflake(32, 32, 6.5, sec, 1.4)
    )

    # 4. crosshair: thin ice spokes + frost ring
    cross = wrap(
        f'<path d="M 32,6 L 32,22 M 32,42 L 32,58 M 6,32 L 22,32 M 42,32 L 58,32" '
        f'stroke="{bg}" stroke-width="5.4" stroke-linecap="round"/>'
        f'<path d="M 32,6 L 32,22 M 32,42 L 32,58 M 6,32 L 22,32 M 42,32 L 58,32" '
        f'stroke="{pri}" stroke-width="2.2" stroke-linecap="round"/>'
        f'<circle cx="32" cy="32" r="7" fill="none" stroke="{bg}" stroke-width="4.4"/>'
        f'<circle cx="32" cy="32" r="7" fill="none" stroke="{sec}" stroke-width="1.8"/>'
        f'<circle cx="32" cy="32" r="1.8" fill="{fg}"/>'
    )

    # 5. resize: icicle double arrows with a flake core
    def resize(angle: float) -> str:
        shape = "M 32,8 L 42,20 L 35.5,20 L 35.5,44 L 42,44 L 32,56 L 22,44 L 28.5,44 L 28.5,20 L 22,20 Z"
        return wrap(
            f'<g transform="rotate({angle} 32 32)">'
            f'<path d="{shape}" fill="{bg}" stroke="{bg}" stroke-width="5" stroke-linejoin="round"/>'
            f'<path d="{shape}" fill="{bg}" stroke="url(#ice)" stroke-width="2.3" stroke-linejoin="round"/>'
            "</g>"
            + snowflake(32, 32, 5.5, sec, 1.6)
        )

    # 6. move: four ice arrows around a snowflake
    arms = "".join(
        f'<path d="M 32,6 L 40,16 L 35,16 L 35,22 L 29,22 L 29,16 L 24,16 Z" '
        f'fill="{bg}" stroke="{pri}" stroke-width="2.2" stroke-linejoin="round" transform="rotate({a} 32 32)"/>'
        for a in (0, 90, 180, 270)
    )
    move = wrap(arms + winter_flake(32, 32, 10, "url(#aur)", bg, fg, w=2.2))

    # 7. grab / grabbing: a hexagonal ice crystal (closes up + turns teal while held)
    def grab(closed: bool) -> str:
        r = 13 if closed else 16
        pts = " ".join(f"{32 + math.cos(math.radians(30 + i * 60)) * r:.2f},{32 + math.sin(math.radians(30 + i * 60)) * r:.2f}" for i in range(6))
        return wrap(
            f'<polygon points="{pts}" fill="{bg}" stroke="{bg}" stroke-width="5" stroke-linejoin="round"/>'
            f'<polygon points="{pts}" fill="{bg}" fill-opacity="0.85" stroke="{sec if closed else pri}" stroke-width="2.6" stroke-linejoin="round"/>'
            + snowflake(32, 32, r - 5, sec if closed else fg, 1.8, rot=30)
        )

    # 8. wait: a spinning snowflake (8 frames over 60 deg = seamless loop)
    def spinner(cx: float, cy: float, r: float, i: int) -> str:
        return winter_flake(cx, cy, r, "url(#ice)", bg, sec if i % 2 else fg, rot=i * 7.5, w=2.6)

    wait = [wrap(spinner(32, 32, 22, i)) for i in range(ANIM_FRAMES)]

    # 9. progress: the pointer flake (smaller) + a mini spinning flake
    plain = winter_flake(25, 25, 19, "url(#ice)", bg, fg)
    progress = [wrap(plain + spinner(49, 49, 10, i)) for i in range(ANIM_FRAMES)]

    # 10. not-allowed: frozen-over stop sign
    no = wrap(
        f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="{bg}" stroke-width="5.4"/>'
        f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="{crit}" stroke-width="3.2"/>'
        f'<line x1="20" y1="20" x2="44" y2="44" stroke="{crit}" stroke-width="3.4" stroke-linecap="round"/>'
        + snowflake(32, 32, 9, pri, 1.2)
    )

    # 11. help / copy: small flake + badge
    def badged(symbol: str, color: str) -> str:
        return wrap(
            plain
            + f'<circle cx="47" cy="47" r="11" fill="{bg}" stroke="{color}" stroke-width="2.6"/>'
            f'<text x="47" y="52.5" text-anchor="middle" font-family="sans-serif" '
            f'font-weight="800" font-size="16" fill="{color}">{symbol}</text>'
        )

    return {
        "default":     (32.0, 32.0, [default]),
        "pointer":     (32.0, 32.0, [pointer]),
        "text":        (32.0, 32.0, [text]),
        "crosshair":   (32.0, 32.0, [cross]),
        "move":        (32.0, 32.0, [move]),
        "grab":        (32.0, 32.0, [grab(False)]),
        "grabbing":    (32.0, 32.0, [grab(True)]),
        "wait":        (32.0, 32.0, wait),
        "progress":    (25.0, 25.0, progress),
        "not-allowed": (32.0, 32.0, [no]),
        "ns-resize":   (32.0, 32.0, [resize(0)]),
        "ew-resize":   (32.0, 32.0, [resize(90)]),
        "nwse-resize": (32.0, 32.0, [resize(-45)]),
        "nesw-resize": (32.0, 32.0, [resize(45)]),
        "help":        (25.0, 25.0, [badged("?", info)]),
        "copy":        (25.0, 25.0, [badged("+", ok)]),
    }


def dpad(cx: float, cy: float, s: float, fill: str, outline: str) -> str:
    """Rounded plus-shaped D-pad, s = arm length from center."""
    w = s * 0.42
    d = (f"M {cx - w},{cy - s} H {cx + w} V {cy - w} H {cx + s} V {cy + w} H {cx + w} V {cy + s} "
         f"H {cx - w} V {cy + w} H {cx - s} V {cy - w} H {cx - w} Z")
    return (f'<path d="{d}" fill="{fill}" stroke="{outline}" stroke-width="2.2" stroke-linejoin="round"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{w * 0.45:.2f}" fill="{outline}" fill-opacity="0.35"/>')


def build_console_svgs(p: dict) -> dict:
    """MINT CONSOLE: chunky toy-plastic cursors in casing mint + button colors."""
    bg = p.get("BG", "#0d2321")
    fg = p.get("FG", "#e6fff5")
    pri = p.get("PRIMARY", "#6fe0c8")
    yel = p.get("SECONDARY", "#ffd84a")
    grn = p.get("OK", "#5fdc72")
    red = p.get("CRIT", "#ff5266")
    blu = p.get("INFO", "#58a8ff")
    ink = "#0b1f1d"   # dark casing outline

    defs = (
        '<filter id="sh" x="-25%" y="-25%" width="150%" height="150%">'
        '<feDropShadow dx="0" dy="1.8" stdDeviation="1.4" flood-color="#000000" flood-opacity="0.6"/></filter>'
        '<linearGradient id="mint" x1="0%" y1="0%" x2="0%" y2="100%">'
        f'<stop offset="0%" stop-color="{fg}"/><stop offset="45%" stop-color="{pri}"/>'
        f'<stop offset="100%" stop-color="{pri}"/></linearGradient>'
    )

    def wrap(inner: str) -> str:
        return svg_wrap(f'<g filter="url(#sh)">{inner}</g>', defs)

    arrow_d = ("M 9,7 C 9,5.6 10.6,4.9 11.7,5.8 L 43.5,31.5 C 45.3,33 44.4,35.8 42.1,36.1 "
               "L 29.5,37.6 L 21.6,48.6 C 20.3,50.4 17.5,49.9 17.0,47.7 L 9,9 Z")

    def arrow(scale: float = 1.0, charm: bool = True) -> str:
        body = (
            f'<path d="{arrow_d}" fill="url(#mint)" stroke="{ink}" stroke-width="3.4" stroke-linejoin="round"/>'
            # glossy plastic highlight
            f'<path d="M 13,12 L 33,28.5 L 25,29.5 L 19.5,37.5 Z" fill="{fg}" fill-opacity="0.45"/>'
        )
        if charm:
            body += dpad(42, 46, 8.5, yel, ink)
        return f'<g transform="scale({scale})">{body}</g>' if scale != 1.0 else body

    def buttons(cx: float, cy: float, r: float, angle: float, br: float) -> str:
        out = f'<g transform="translate({cx},{cy}) rotate({angle})">'
        for i, c in enumerate((yel, red, blu, grn)):
            a = math.radians(i * 90)
            out += (f'<circle cx="{math.cos(a) * r:.2f}" cy="{math.sin(a) * r:.2f}" r="{br}" '
                    f'fill="{c}" stroke="{ink}" stroke-width="2"/>')
        return out + "</g>"

    default = wrap(arrow())
    # links: arrow + red "A" button
    pointer = wrap(
        arrow(charm=False)
        + f'<circle cx="43" cy="45" r="10" fill="{red}" stroke="{ink}" stroke-width="2.6"/>'
        f'<text x="43" y="50" text-anchor="middle" font-family="Rubik, sans-serif" font-weight="800" '
        f'font-size="13" fill="{fg}">A</text>'
    )
    text = wrap(
        f'<path d="M 22,11 Q 32,15 42,11 M 22,53 Q 32,49 42,53 M 32,13 L 32,51" fill="none" '
        f'stroke="{ink}" stroke-width="7" stroke-linecap="round"/>'
        f'<path d="M 22,11 Q 32,15 42,11 M 22,53 Q 32,49 42,53 M 32,13 L 32,51" fill="none" '
        f'stroke="{pri}" stroke-width="3.4" stroke-linecap="round"/>'
        f'<circle cx="32" cy="32" r="3.6" fill="{yel}" stroke="{ink}" stroke-width="1.4"/>'
    )
    cross = wrap(
        f'<path d="M 32,6 L 32,22 M 32,42 L 32,58 M 6,32 L 22,32 M 42,32 L 58,32" stroke="{ink}" '
        f'stroke-width="6" stroke-linecap="round"/>'
        f'<path d="M 32,6 L 32,22 M 32,42 L 32,58 M 6,32 L 22,32 M 42,32 L 58,32" stroke="{pri}" '
        f'stroke-width="2.8" stroke-linecap="round"/>'
        f'<circle cx="32" cy="32" r="6" fill="none" stroke="{ink}" stroke-width="4.6"/>'
        f'<circle cx="32" cy="32" r="6" fill="none" stroke="{yel}" stroke-width="2.2"/>'
    )

    def resize(angle: float) -> str:
        shape = "M 32,8 L 42,20 L 35.5,20 L 35.5,44 L 42,44 L 32,56 L 22,44 L 28.5,44 L 28.5,20 L 22,20 Z"
        return wrap(
            f'<g transform="rotate({angle} 32 32)"><path d="{shape}" fill="{pri}" stroke="{ink}" '
            f'stroke-width="3" stroke-linejoin="round"/></g>'
            f'<circle cx="32" cy="32" r="3.8" fill="{yel}" stroke="{ink}" stroke-width="1.4"/>'
        )

    move = wrap(dpad(32, 32, 22, yel, ink)
                + "".join(f'<path d="M 32,13 L 36,19 L 28,19 Z" fill="{ink}" transform="rotate({a} 32 32)"/>'
                          for a in (0, 90, 180, 270)))
    grab_open = wrap(dpad(32, 32, 17, pri, ink))
    grab_closed = wrap(dpad(32, 32, 13, yel, ink))

    wait = [wrap(f'<circle cx="32" cy="32" r="21" fill="{bg}" fill-opacity="0.85" stroke="{ink}" stroke-width="3"/>'
                 + buttons(32, 32, 12, i * 11.25, 6.5)) for i in range(ANIM_FRAMES)]
    progress = [wrap(arrow(0.84, charm=False)
                     + f'<circle cx="47" cy="47" r="13" fill="{bg}" fill-opacity="0.85" stroke="{ink}" stroke-width="2.4"/>'
                     + buttons(47, 47, 7, i * 11.25, 4)) for i in range(ANIM_FRAMES)]
    no = wrap(
        f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="{ink}" stroke-width="6"/>'
        f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="{red}" stroke-width="3.4"/>'
        f'<line x1="20" y1="20" x2="44" y2="44" stroke="{red}" stroke-width="3.8" stroke-linecap="round"/>'
    )

    def badged(symbol: str, color: str) -> str:
        return wrap(
            arrow(0.84, charm=False)
            + f'<circle cx="46" cy="46" r="11.5" fill="{color}" stroke="{ink}" stroke-width="2.6"/>'
            f'<text x="46" y="51.5" text-anchor="middle" font-family="Rubik, sans-serif" font-weight="800" '
            f'font-size="16" fill="{ink}">{symbol}</text>'
        )

    return {
        "default":     (9.0, 6.0, [default]),
        "pointer":     (9.0, 6.0, [pointer]),
        "text":        (32.0, 32.0, [text]),
        "crosshair":   (32.0, 32.0, [cross]),
        "move":        (32.0, 32.0, [move]),
        "grab":        (32.0, 32.0, [grab_open]),
        "grabbing":    (32.0, 32.0, [grab_closed]),
        "wait":        (32.0, 32.0, wait),
        "progress":    (7.5, 5.0, progress),
        "not-allowed": (32.0, 32.0, [no]),
        "ns-resize":   (32.0, 32.0, [resize(0)]),
        "ew-resize":   (32.0, 32.0, [resize(90)]),
        "nwse-resize": (32.0, 32.0, [resize(-45)]),
        "nesw-resize": (32.0, 32.0, [resize(45)]),
        "help":        (7.5, 5.0, [badged("?", blu)]),
        "copy":        (7.5, 5.0, [badged("+", grn)]),
    }


def build_svgs(style: str, p: dict) -> dict:
    """Return dict[cursor_name] = (hot_x_64, hot_y_64, [svg_frame_0, ...])."""
    if style == "winter":
        return build_winter_svgs(p)
    if style == "console":
        return build_console_svgs(p)
    bg = p.get("BG", "#0a0a0f")
    surf = p.get("SURFACE", "#161622")
    fg = p.get("FG", "#d4e4f7")
    pri = p.get("PRIMARY", "#00f0ff")
    sec = p.get("SECONDARY", "#ff2bd6")
    ok = p.get("OK", "#39ff14")
    warn = p.get("WARN", "#ff9f1c")
    crit = p.get("CRIT", "#ff2a4d")
    info = p.get("INFO", "#7b61ff")

    # Reusable SVG filter for crisp dark drop shadow (visibility on light & dark apps)
    shadow_def = (
        '<filter id="sh" x="-25%" y="-25%" width="150%" height="150%">'
        '<feDropShadow dx="0" dy="1.8" stdDeviation="1.6" flood-color="#000000" flood-opacity="0.72"/>'
        "</filter>"
    )

    # ── 1. DEFAULT ARROW ──────────────────────────────────────────────
    def default_body(with_charm: bool = True) -> tuple[str, str]:
        if style == "sakura":
            defs = shadow_def + (
                f'<linearGradient id="sk" x1="0%" y1="0%" x2="100%" y2="100%">'
                f'<stop offset="0%" stop-color="{fg}"/>'
                f'<stop offset="55%" stop-color="{pri}"/>'
                f'<stop offset="100%" stop-color="{sec}"/>'
                f"</linearGradient>"
            )
            # Plump rounded anime pointer + cute 5-petal blossom charm at tail
            charm = sakura_flower(43.5, 47.0, 7.2, pri, bg, fg, rot=18) if with_charm else ""
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 10,8 C 10,6.5 11.8,6.0 13.0,7.0 L 44.5,31.5 '
                f'C 46.5,33.1 45.6,36.2 43.0,36.6 L 31.2,38.4 L 37.8,51.2 '
                f'C 38.8,53.2 37.9,55.6 35.9,56.5 L 33.4,57.6 '
                f'C 31.4,58.5 29.1,57.6 28.2,55.6 L 21.8,42.8 L 13.6,50.8 '
                f'C 11.7,52.6 8.5,51.3 8.5,48.6 L 8.5,10.0 C 8.5,8.8 9.1,8.0 10,8 Z" '
                f'fill="url(#sk)" stroke="{bg}" stroke-width="3.2" stroke-linejoin="round"/>'
                # soft inner gloss highlight
                f'<path d="M 13.5,13.5 L 36.0,31.5 L 25.5,33.2 L 13.5,43.0 Z" '
                f'fill="{fg}" fill-opacity="0.34"/>'
                + charm
                + "</g>"
            )
            return defs, body

        if style == "blackhole":
            defs = shadow_def + (
                f'<linearGradient id="bh_rim" x1="0%" y1="0%" x2="100%" y2="100%">'
                f'<stop offset="0%" stop-color="#fff4e0"/>'
                f'<stop offset="35%" stop-color="{sec}"/>'
                f'<stop offset="72%" stop-color="{pri}"/>'
                f'<stop offset="100%" stop-color="{info}"/>'
                f"</linearGradient>"
                f'<radialGradient id="bh_orb" cx="45%" cy="45%" r="55%">'
                f'<stop offset="0%" stop-color="#000000"/>'
                f'<stop offset="68%" stop-color="#000000"/>'
                f'<stop offset="86%" stop-color="{pri}"/>'
                f'<stop offset="100%" stop-color="{sec}"/>'
                f"</radialGradient>"
            )
            # Swept-back cosmic crescent dart + tiny orbiting event-horizon orb in the notch
            charm = (
                f'<ellipse cx="43.5" cy="46.5" rx="11.5" ry="3.8" transform="rotate(-24 43.5 46.5)" '
                f'fill="none" stroke="{pri}" stroke-width="2.0" stroke-opacity="0.92"/>'
                f'<circle cx="43.5" cy="46.5" r="5.4" fill="url(#bh_orb)" stroke="{sec}" stroke-width="1.2"/>'
                f'<path d="M 33.2,51.0 A 11.5,3.8 -24 0,0 53.8,42.0" '
                f'fill="none" stroke="#fff4e0" stroke-width="1.4" stroke-linecap="round"/>'
                if with_charm else ""
            )
            body = (
                '<g filter="url(#sh)">'
                # dark contrast outer rim
                f'<path d="M 8,6 L 48,30 C 37,33 32,37 29,49 L 8,6 Z" '
                f'fill="#000000" stroke="#000000" stroke-width="5.2" stroke-linejoin="round"/>'
                # main singularity spearhead
                f'<path d="M 8,6 L 48,30 C 37,33 32,37 29,49 L 8,6 Z" '
                f'fill="{bg}" stroke="url(#bh_rim)" stroke-width="2.8" stroke-linejoin="round"/>'
                # inner gravitational-lens streak
                f'<path d="M 12.5,11.5 L 38.5,28.5 C 32.5,30.5 29.5,33.5 27.5,41.0 Z" '
                f'fill="{info}" fill-opacity="0.22"/>'
                + charm
                + "</g>"
            )
            return defs, body

        # CYBER MACHINE: sharp angular mecha-HUD blade, split core, neon cyan rim + magenta notch
        defs = shadow_def + (
            f'<linearGradient id="cy_rim" x1="0%" y1="0%" x2="100%" y2="100%">'
            f'<stop offset="0%" stop-color="{pri}"/>'
            f'<stop offset="68%" stop-color="{pri}"/>'
            f'<stop offset="100%" stop-color="{sec}"/>'
            f"</linearGradient>"
        )
        body = (
            '<g filter="url(#sh)">'
            # dark outer contrast border (razor visible on white backgrounds)
            f'<polygon points="8,6 47,30 31,33 38,53 31,56 24,37 11,47" '
            f'fill="{bg}" stroke="#000000" stroke-width="5.2" stroke-linejoin="miter"/>'
            # sharp neon cyber blade
            f'<polygon points="8,6 47,30 31,33 38,53 31,56 24,37 11,47" '
            f'fill="{bg}" stroke="url(#cy_rim)" stroke-width="2.5" stroke-linejoin="miter"/>'
            # inner HUD spine line + magenta power core
            f'<line x1="11" y1="11" x2="29" y2="31" stroke="{pri}" stroke-width="1.5" stroke-opacity="0.75"/>'
            f'<polygon points="27,36 33,35 36.5,48.5 32,50.5" fill="{sec}"/>'
            f'<rect x="14" y="29" width="4.5" height="4.5" fill="{pri}" fill-opacity="0.85"/>'
            "</g>"
        )
        return defs, body

    # ── 2. POINTER (LINK / HAND) ──────────────────────────────────────
    def pointer_svg() -> tuple[float, float, str]:
        if style == "sakura":
            defs = shadow_def + (
                f'<linearGradient id="skp" x1="0%" y1="0%" x2="100%" y2="100%">'
                f'<stop offset="0%" stop-color="{fg}"/>'
                f'<stop offset="100%" stop-color="{pri}"/>'
                f"</linearGradient>"
            )
            # Cute rounded pointing hand with a pink blossom cuff
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 24,8 C 24,5.5 28.5,5.5 28.5,8 L 28.5,24 '
                f'C 30.5,22.2 34.5,22.8 34.8,26 C 36.8,24.5 40.8,25.2 41.0,28.5 '
                f'C 43.2,27.5 46.5,28.8 46.5,32.5 L 46.5,40.5 '
                f'C 46.5,49.5 39.5,55.5 31.0,55.5 C 23.0,55.5 18.0,50.0 15.0,43.0 '
                f'L 11.2,34.5 C 10.0,31.8 13.5,29.2 16.0,31.2 L 21.5,35.5 L 21.5,10 '
                f'C 21.5,8.6 22.6,8 24,8 Z" '
                f'fill="url(#skp)" stroke="{bg}" stroke-width="3.2" stroke-linejoin="round"/>'
                # cute heart jewel on back of hand
                f'<path d="M 31.5,45.5 C 31.5,45.5 25.5,41.5 25.5,38.0 C 25.5,36.0 27.3,34.8 29.0,35.6 '
                f'C 30.2,36.2 31.0,37.2 31.5,38.0 C 32.0,37.2 32.8,36.2 34.0,35.6 '
                f'C 35.7,34.8 37.5,36.0 37.5,38.0 C 37.5,41.5 31.5,45.5 31.5,45.5 Z" '
                f'fill="{sec}" stroke="{bg}" stroke-width="1.3"/>'
                "</g>"
            )
            return 25.0, 7.0, svg_wrap(body, defs)

        if style == "blackhole":
            defs = shadow_def + (
                f'<linearGradient id="bhp" x1="0%" y1="0%" x2="100%" y2="100%">'
                f'<stop offset="0%" stop-color="#fff4e0"/>'
                f'<stop offset="45%" stop-color="{sec}"/>'
                f'<stop offset="100%" stop-color="{pri}"/>'
                f"</linearGradient>"
            )
            # Orbital golden pointer dart with lensed ring halo
            body = (
                '<g filter="url(#sh)">'
                f'<circle cx="32" cy="36" r="14" fill="none" stroke="{info}" stroke-width="4.5" stroke-opacity="0.45"/>'
                f'<circle cx="32" cy="36" r="14" fill="{bg}" fill-opacity="0.88" stroke="url(#bhp)" stroke-width="2.6"/>'
                f'<path d="M 14,7 L 36,24 L 26,27 L 23,37 Z" '
                f'fill="#000000" stroke="#000000" stroke-width="4.8" stroke-linejoin="round"/>'
                f'<path d="M 14,7 L 36,24 L 26,27 L 23,37 Z" '
                f'fill="{sec}" stroke="#fff4e0" stroke-width="1.8" stroke-linejoin="round"/>'
                f'<circle cx="32" cy="36" r="5.5" fill="#000000" stroke="{pri}" stroke-width="1.8"/>'
                "</g>"
            )
            return 14.0, 7.0, svg_wrap(body, defs)

        # CYBER MACHINE: cyber diamond-stylus + magenta target lock brackets
        body = (
            '<g filter="url(#sh)">'
            # tactical lock-on corner brackets around the hover target
            f'<path d="M 15,29 L 15,21 L 23,21 M 49,29 L 49,21 L 41,21 '
            f'M 15,45 L 15,53 L 23,53 M 49,45 L 49,53 L 41,53" '
            f'fill="none" stroke="#000000" stroke-width="5.2" stroke-linecap="square"/>'
            f'<path d="M 15,29 L 15,21 L 23,21 M 49,29 L 49,21 L 41,21 '
            f'M 15,45 L 15,53 L 23,53 M 49,45 L 49,53 L 41,53" '
            f'fill="none" stroke="{sec}" stroke-width="2.4" stroke-linecap="square"/>'
            # sharp neon cyber pointer chevron
            f'<polygon points="18,7 41,27 29,29 26,41" fill="{bg}" stroke="#000000" stroke-width="5.0"/>'
            f'<polygon points="18,7 41,27 29,29 26,41" fill="{pri}" stroke="{fg}" stroke-width="1.6"/>'
            f'<rect x="30" y="34" width="6" height="6" fill="{bg}" stroke="{pri}" stroke-width="2.0"/>'
            "</g>"
        )
        return 18.0, 7.0, svg_wrap(body, shadow_def)

    # ── 3. TEXT (I-BEAM) ──────────────────────────────────────────────
    def text_svg() -> str:
        if style == "sakura":
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 22,12 Q 32,16 42,12 M 22,52 Q 32,48 42,52 M 32,14 L 32,50" '
                f'fill="none" stroke="{bg}" stroke-width="6.5" stroke-linecap="round"/>'
                f'<path d="M 22,12 Q 32,16 42,12 M 22,52 Q 32,48 42,52 M 32,14 L 32,50" '
                f'fill="none" stroke="{pri}" stroke-width="3.2" stroke-linecap="round"/>'
                f'<circle cx="32" cy="32" r="3.2" fill="{sec}" stroke="{bg}" stroke-width="1.2"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)

        if style == "blackhole":
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 22,12 L 42,12 M 22,52 L 42,52 M 32,12 L 32,52" '
                f'fill="none" stroke="#000000" stroke-width="6.4" stroke-linecap="round"/>'
                f'<path d="M 22,12 L 42,12 M 22,52 L 42,52" '
                f'fill="none" stroke="{info}" stroke-width="2.8" stroke-linecap="round"/>'
                f'<line x1="32" y1="12" x2="32" y2="52" stroke="{sec}" stroke-width="2.8" stroke-linecap="round"/>'
                f'<circle cx="32" cy="32" r="3.6" fill="#000000" stroke="{pri}" stroke-width="1.8"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)

        # CYBER MACHINE: sharp monospace terminal caret I-beam
        body = (
            '<g filter="url(#sh)">'
            f'<path d="M 22,11 L 42,11 M 22,53 L 42,53 M 32,11 L 32,53 M 27,32 L 37,32" '
            f'fill="none" stroke="#000000" stroke-width="6.0" stroke-linecap="square"/>'
            f'<path d="M 22,11 L 42,11 M 22,53 L 42,53 M 32,11 L 32,53" '
            f'fill="none" stroke="{pri}" stroke-width="2.6" stroke-linecap="square"/>'
            f'<line x1="27" y1="32" x2="37" y2="32" stroke="{sec}" stroke-width="2.6"/>'
            "</g>"
        )
        return svg_wrap(body, shadow_def)

    # ── 4. CROSSHAIR ──────────────────────────────────────────────────
    def crosshair_svg() -> str:
        if style == "sakura":
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 32,8 L 32,24 M 32,40 L 32,56 M 8,32 L 24,32 M 40,32 L 56,32" '
                f'stroke="{bg}" stroke-width="6.0" stroke-linecap="round"/>'
                f'<path d="M 32,8 L 32,24 M 32,40 L 32,56 M 8,32 L 24,32 M 40,32 L 56,32" '
                f'stroke="{pri}" stroke-width="2.8" stroke-linecap="round"/>'
                f'<circle cx="32" cy="32" r="5.5" fill="none" stroke="{sec}" stroke-width="2.4"/>'
                f'<circle cx="32" cy="32" r="2.2" fill="{fg}"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)

        if style == "blackhole":
            body = (
                '<g filter="url(#sh)">'
                f'<path d="M 32,8 L 32,21 M 32,43 L 32,56 M 8,32 L 21,32 M 43,32 L 56,32" '
                f'stroke="#000000" stroke-width="5.6" stroke-linecap="round"/>'
                f'<path d="M 32,8 L 32,21 M 32,43 L 32,56 M 8,32 L 21,32 M 43,32 L 56,32" '
                f'stroke="{sec}" stroke-width="2.4" stroke-linecap="round"/>'
                f'<circle cx="32" cy="32" r="10.5" fill="none" stroke="#000000" stroke-width="4.8"/>'
                f'<circle cx="32" cy="32" r="10.5" fill="none" stroke="{pri}" stroke-width="2.2"/>'
                f'<circle cx="32" cy="32" r="2.4" fill="{info}"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)

        # CYBER MACHINE: precision HUD reticle
        body = (
            '<g filter="url(#sh)">'
            f'<path d="M 32,7 L 32,23 M 32,41 L 32,57 M 7,32 L 23,32 M 41,32 L 57,32" '
            f'stroke="#000000" stroke-width="5.6"/>'
            f'<path d="M 32,7 L 32,23 M 32,41 L 32,57 M 7,32 L 23,32 M 41,32 L 57,32" '
            f'stroke="{pri}" stroke-width="2.4"/>'
            f'<rect x="23" y="23" width="18" height="18" fill="none" stroke="{bg}" stroke-width="4.0"/>'
            f'<rect x="23" y="23" width="18" height="18" fill="none" stroke="{pri}" stroke-width="1.6"/>'
            f'<rect x="30" y="30" width="4" height="4" fill="{sec}"/>'
            "</g>"
        )
        return svg_wrap(body, shadow_def)

    # ── 5. RESIZE ARROWS (NS, EW, NWSE, NESW) ─────────────────────────
    def resize_svg(angle: float) -> str:
        round_cap = "round" if style != "cyber" else "miter"
        c_fill = pri if style == "sakura" else bg
        c_stroke = bg if style == "sakura" else pri
        c_mid = sec if style != "blackhole" else sec
        if style == "sakura":
            inner = (
                f'<path d="M 32,9 L 42,21 L 35.5,21 L 35.5,43 L 42,43 L 32,55 L 22,43 L 28.5,43 L 28.5,21 L 22,21 Z" '
                f'fill="{c_fill}" stroke="{bg}" stroke-width="3.2" stroke-linejoin="round"/>'
                f'<circle cx="32" cy="32" r="3.4" fill="{c_mid}"/>'
            )
        elif style == "blackhole":
            inner = (
                f'<path d="M 32,8 L 42,21 L 35,19 L 35,45 L 42,43 L 32,56 L 22,43 L 29,45 L 29,19 L 22,21 Z" '
                f'fill="#000000" stroke="#000000" stroke-width="4.8" stroke-linejoin="round"/>'
                f'<path d="M 32,8 L 42,21 L 35,19 L 35,45 L 42,43 L 32,56 L 22,43 L 29,45 L 29,19 L 22,21 Z" '
                f'fill="{bg}" stroke="{pri}" stroke-width="2.4" stroke-linejoin="round"/>'
                f'<circle cx="32" cy="32" r="3.8" fill="#000000" stroke="{sec}" stroke-width="1.8"/>'
            )
        else:
            inner = (
                f'<polygon points="32,8 42,20 35,20 35,44 42,44 32,56 22,44 29,44 29,20 22,20" '
                f'fill="{bg}" stroke="#000000" stroke-width="5.0" stroke-linejoin="{round_cap}"/>'
                f'<polygon points="32,8 42,20 35,20 35,44 42,44 32,56 22,44 29,44 29,20 22,20" '
                f'fill="{bg}" stroke="{c_stroke}" stroke-width="2.3" stroke-linejoin="{round_cap}"/>'
                f'<rect x="29.5" y="29.5" width="5" height="5" fill="{c_mid}"/>'
            )
        body = f'<g filter="url(#sh)" transform="rotate({angle} 32 32)">{inner}</g>'
        return svg_wrap(body, shadow_def)

    # ── 6. MOVE (4-WAY) ───────────────────────────────────────────────
    def move_svg() -> str:
        arms = ""
        for a in (0, 90, 180, 270):
            if style == "sakura":
                arms += (
                    f'<path d="M 32,8 L 40,18 L 35,18 L 35,28 L 29,28 L 29,18 L 24,18 Z" '
                    f'fill="{pri}" stroke="{bg}" stroke-width="2.8" stroke-linejoin="round" transform="rotate({a} 32 32)"/>'
                )
            elif style == "blackhole":
                arms += (
                    f'<path d="M 32,8 L 40,19 L 34.5,18 L 34.5,27 L 29.5,27 L 29.5,18 L 24,19 Z" '
                    f'fill="{bg}" stroke="{pri}" stroke-width="2.4" stroke-linejoin="round" transform="rotate({a} 32 32)"/>'
                )
            else:
                arms += (
                    f'<polygon points="32,8 40,18 35,18 35,27 29,27 29,18 24,18" '
                    f'fill="{bg}" stroke="{pri}" stroke-width="2.2" transform="rotate({a} 32 32)"/>'
                )
        center = (
            f'<circle cx="32" cy="32" r="5.5" fill="{sec}" stroke="{bg}" stroke-width="2.0"/>'
            if style != "cyber"
            else f'<rect x="27.5" y="27.5" width="9" height="9" fill="{sec}" stroke="{bg}" stroke-width="2.0"/>'
        )
        return svg_wrap(f'<g filter="url(#sh)">{arms}{center}</g>', shadow_def)

    # ── 7. GRAB / GRABBING ────────────────────────────────────────────
    def grab_svg(closed: bool) -> str:
        r = 12 if closed else 15
        if style == "sakura":
            body = (
                '<g filter="url(#sh)">'
                f'<circle cx="32" cy="32" r="{r}" fill="{pri}" stroke="{bg}" stroke-width="3.2"/>'
                f'<circle cx="32" cy="32" r="{r - 5}" fill="{sec if closed else fg}" stroke="{bg}" stroke-width="1.6"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)
        if style == "blackhole":
            body = (
                '<g filter="url(#sh)">'
                f'<circle cx="32" cy="32" r="{r}" fill="#000000" stroke="{pri if closed else sec}" stroke-width="3.2"/>'
                f'<circle cx="32" cy="32" r="{r - 6}" fill="{info if closed else bg}" stroke="{sec}" stroke-width="1.6"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)
        # CYBER MACHINE: diamond grip
        pts = f"32,{32-r} {32+r},32 32,{32+r} {32-r},32"
        in_r = r - 6
        in_pts = f"32,{32-in_r} {32+in_r},32 32,{32+in_r} {32-in_r},32"
        body = (
            '<g filter="url(#sh)">'
            f'<polygon points="{pts}" fill="{bg}" stroke="#000000" stroke-width="5.0"/>'
            f'<polygon points="{pts}" fill="{bg}" stroke="{sec if closed else pri}" stroke-width="2.6"/>'
            f'<polygon points="{in_pts}" fill="{pri if closed else sec}"/>'
            "</g>"
        )
        return svg_wrap(body, shadow_def)

    # ── 8. WAIT (ANIMATED 8 FRAMES) ───────────────────────────────────
    def spinner_group(cx: float, cy: float, r: float, angle: float) -> str:
        if style == "sakura":
            return (
                f'<g transform="translate({cx},{cy}) rotate({angle})">'
                + sakura_flower(0, 0, r * 0.95, pri, bg, sec, rot=0)
                + f'<circle cx="0" cy="0" r="{r * 0.24:.2f}" fill="{fg}"/>'
                + "</g>"
            )
        if style == "blackhole":
            return (
                f'<g transform="translate({cx},{cy})">'
                f'<circle cx="0" cy="0" r="{r:.2f}" fill="#000000" stroke="{info}" stroke-width="2.4" stroke-opacity="0.7"/>'
                f'<g transform="rotate({angle})">'
                f'<path d="M 0,{-r:.2f} A {r:.2f},{r:.2f} 0 0,1 {r:.2f},0" fill="none" stroke="{sec}" stroke-width="3.6" stroke-linecap="round"/>'
                f'<path d="M 0,{r:.2f} A {r:.2f},{r:.2f} 0 0,1 {-r:.2f},0" fill="none" stroke="{pri}" stroke-width="3.2" stroke-linecap="round"/>'
                f'<circle cx="0" cy="{-r:.2f}" r="2.6" fill="#fff4e0"/>'
                "</g>"
                f'<circle cx="0" cy="0" r="{r * 0.48:.2f}" fill="#000000" stroke="{pri}" stroke-width="1.2"/>'
                "</g>"
            )
        # CYBER MACHINE: dual segmented neon arc HUD loader
        return (
            f'<g transform="translate({cx},{cy})">'
            f'<circle cx="0" cy="0" r="{r:.2f}" fill="{bg}" fill-opacity="0.88" stroke="#000000" stroke-width="5.2"/>'
            f'<g transform="rotate({angle})">'
            f'<path d="M 0,{-r:.2f} A {r:.2f},{r:.2f} 0 0,1 {r:.2f},0" fill="none" stroke="{pri}" stroke-width="3.4"/>'
            f'<path d="M 0,{r:.2f} A {r:.2f},{r:.2f} 0 0,1 {-r:.2f},0" fill="none" stroke="{sec}" stroke-width="3.4"/>'
            "</g>"
            f'<rect x="{-r*0.25:.2f}" y="{-r*0.25:.2f}" width="{r*0.5:.2f}" height="{r*0.5:.2f}" fill="{pri}"/>'
            "</g>"
        )

    wait_frames = [
        svg_wrap(f'<g filter="url(#sh)">{spinner_group(32, 32, 16, i * 45)}</g>', shadow_def)
        for i in range(ANIM_FRAMES)
    ]

    # ── 9. PROGRESS (DEFAULT + MINI SPINNER, 8 FRAMES) ────────────────
    def_defs, def_body = default_body(with_charm=True)
    plain_defs, plain_body = default_body(with_charm=False)
    progress_frames = [
        svg_wrap(
            f'<g transform="scale(0.84) translate(0,0)">{plain_body}</g>'
            f'<g filter="url(#sh)">{spinner_group(47, 47, 10.5, i * 45)}</g>',
            plain_defs,
        )
        for i in range(ANIM_FRAMES)
    ]

    # ── 10. NOT-ALLOWED ───────────────────────────────────────────────
    def not_allowed_svg() -> str:
        if style == "cyber":
            body = (
                '<g filter="url(#sh)">'
                f'<polygon points="32,12 52,32 32,52 12,32" fill="{bg}" stroke="#000000" stroke-width="5.6"/>'
                f'<polygon points="32,12 52,32 32,52 12,32" fill="{bg}" stroke="{crit}" stroke-width="3.2"/>'
                f'<line x1="23" y1="23" x2="41" y2="41" stroke="{crit}" stroke-width="3.4"/>'
                f'<line x1="41" y1="23" x2="23" y2="41" stroke="{crit}" stroke-width="3.4"/>'
                "</g>"
            )
            return svg_wrap(body, shadow_def)
        body = (
            '<g filter="url(#sh)">'
            f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="#000000" stroke-width="5.4"/>'
            f'<circle cx="32" cy="32" r="17" fill="{bg}" stroke="{crit}" stroke-width="3.4"/>'
            f'<line x1="20" y1="20" x2="44" y2="44" stroke="{crit}" stroke-width="3.6" stroke-linecap="round"/>'
            "</g>"
        )
        return svg_wrap(body, shadow_def)

    # ── 11. HELP & COPY (DEFAULT + BADGE) ─────────────────────────────
    def badged_default(symbol: str, badge_color: str) -> str:
        r_shape = (
            f'<rect x="35" y="35" width="22" height="22" fill="{bg}" stroke="{badge_color}" stroke-width="2.4"/>'
            if style == "cyber"
            else f'<circle cx="46" cy="46" r="11.5" fill="{bg}" stroke="{badge_color}" stroke-width="2.6"/>'
        )
        body = (
            f'<g transform="scale(0.84)">{plain_body}</g>'
            f'<g filter="url(#sh)">{r_shape}'
            f'<text x="46" y="51.5" text-anchor="middle" font-family="sans-serif" '
            f'font-weight="800" font-size="16" fill="{badge_color}">{symbol}</text></g>'
        )
        return svg_wrap(body, plain_defs)

    ptr_hx, ptr_hy, ptr_svg = pointer_svg()
    default_svg = svg_wrap(def_body, def_defs)

    return {
        "default":     (8.0, 6.0, [default_svg]),
        "pointer":     (ptr_hx, ptr_hy, [ptr_svg]),
        "text":        (32.0, 32.0, [text_svg()]),
        "crosshair":   (32.0, 32.0, [crosshair_svg()]),
        "move":        (32.0, 32.0, [move_svg()]),
        "grab":        (32.0, 32.0, [grab_svg(False)]),
        "grabbing":    (32.0, 32.0, [grab_svg(True)]),
        "wait":        (32.0, 32.0, wait_frames),
        "progress":    (8.0, 6.0, progress_frames),
        "not-allowed": (32.0, 32.0, [not_allowed_svg()]),
        "ns-resize":   (32.0, 32.0, [resize_svg(0)]),
        "ew-resize":   (32.0, 32.0, [resize_svg(90)]),
        "nwse-resize": (32.0, 32.0, [resize_svg(-45)]),
        "nesw-resize": (32.0, 32.0, [resize_svg(45)]),
        "help":        (8.0, 6.0, [badged_default("?", info)]),
        "copy":        (8.0, 6.0, [badged_default("+", ok)]),
    }


# ══════════════════════════════════════════════════════════════════════
#  RENDERING & PACKAGING (HYPRCURSOR + XCURSOR)
# ══════════════════════════════════════════════════════════════════════

def render_svg_rgba(svg_text: str, size: int) -> Image.Image:
    proc = subprocess.run(
        ["rsvg-convert", "-w", str(size), "-h", str(size), "-f", "png"],
        input=svg_text.encode("utf-8"),
        capture_output=True,
        check=True,
    )
    return Image.open(io.BytesIO(proc.stdout)).convert("RGBA")


def rgba_to_xcursor_bytes(img: Image.Image) -> bytes:
    arr = np.asarray(img, dtype=np.uint16)  # H x W x 4 (R, G, B, A)
    a = arr[:, :, 3]
    r = (arr[:, :, 0] * a + 127) // 255
    g = (arr[:, :, 1] * a + 127) // 255
    b = (arr[:, :, 2] * a + 127) // 255
    bgra = np.stack([b, g, r, a], axis=-1).astype(np.uint8)
    return bgra.tobytes()


def write_xcursor(path: Path, frames_by_size: list[tuple[int, int, int, int, bytes]]) -> None:
    """Write standard X11 Xcursor binary file.
    frames_by_size: list of (size, xhot, yhot, delay_ms, premul_bgra_bytes).
    """
    ntoc = len(frames_by_size)
    offset = 16 + ntoc * 12
    tocs = []
    chunks = []
    for size, xhot, yhot, delay, pixels in frames_by_size:
        tocs.append(struct.pack("<III", 0xFFFD0002, size, offset))
        chunk_hdr = struct.pack(
            "<9I", 36, 0xFFFD0002, size, 1, size, size, xhot, yhot, delay
        )
        chunks.append(chunk_hdr)
        chunks.append(pixels)
        offset += 36 + len(pixels)

    header = struct.pack("<4sIII", b"Xcur", 16, 0x00010000, ntoc)
    path.write_bytes(header + b"".join(tocs) + b"".join(chunks))


def theme_hash(conf: dict) -> str:
    keys = ("CURSOR_STYLE", "CURSOR_THEME", "BG", "SURFACE", "FG", "PRIMARY", "SECONDARY", "OK", "WARN", "CRIT", "INFO")
    blob = "|".join(f"{k}={conf.get(k, '')}" for k in keys) + "|v2"
    return hashlib.sha256(blob.encode()).hexdigest()[:16]


def build_theme(conf_path: Path, force: bool = False) -> Path:
    conf = parse_conf(conf_path)
    style = conf.get("CURSOR_STYLE", conf.get("LOCK", "cyber"))
    name = conf.get("CURSOR_THEME", f"sugrx-{style}")
    display = conf.get("NAME", style.upper())
    dest = ICONS_DIR / name
    stamp = dest / ".palette-hash"
    h = theme_hash(conf)

    if not force and stamp.exists() and stamp.read_text().strip() == h and (dest / "cursors/default").exists():
        return dest

    svgs = build_svgs(style, conf)

    with tempfile.TemporaryDirectory(prefix="sugrx-cur-") as tmp:
        tmp_p = Path(tmp)
        hc_src = tmp_p / "hc_src"
        hc_out = tmp_p / "hc_out"
        (hc_src / "hyprcursors").mkdir(parents=True)
        hc_out.mkdir(parents=True)

        (hc_src / "manifest.hl").write_text(
            f"name = {name}\n"
            f"description = {display} custom pointer theme\n"
            f"version = 1.0\n"
            f"cursors_directory = hyprcursors\n"
        )

        # 1. Prepare Hyprcursor SVG sources + render Xcursor binaries
        xcur_dir = tmp_p / "cursors"
        xcur_dir.mkdir(parents=True)

        for cname, (hx64, hy64, frames) in svgs.items():
            # Hyprcursor source folder
            cdir = hc_src / "hyprcursors" / cname
            cdir.mkdir(parents=True)
            meta_lines = [
                "resize_algorithm = none",
                f"hotspot_x = {hx64 / 64.0:.5f}",
                f"hotspot_y = {hy64 / 64.0:.5f}",
            ]
            for alias in ALIASES.get(cname, []):
                meta_lines.append(f"define_override = {alias}")
            for idx, svg_text in enumerate(frames):
                fname = f"frame_{idx}.svg"
                (cdir / fname).write_text(svg_text)
                if len(frames) > 1:
                    meta_lines.append(f"define_size = 0, {fname}, {ANIM_DELAY_MS}")
                else:
                    meta_lines.append(f"define_size = 0, {fname}")
            (cdir / "meta.hl").write_text("\n".join(meta_lines) + "\n")

            # Xcursor binary (all sizes, animated frames if >1)
            xframes = []
            delay = ANIM_DELAY_MS if len(frames) > 1 else 0
            for sz in XCURSOR_SIZES:
                xh = min(sz - 1, max(0, int(round(hx64 * sz / 64.0))))
                yh = min(sz - 1, max(0, int(round(hy64 * sz / 64.0))))
                for svg_text in frames:
                    img = render_svg_rgba(svg_text, sz)
                    xframes.append((sz, xh, yh, delay, rgba_to_xcursor_bytes(img)))
            write_xcursor(xcur_dir / cname, xframes)
            for alias in ALIASES.get(cname, []):
                link = xcur_dir / alias
                if not link.exists() and not link.is_symlink():
                    os.symlink(cname, link)

        # 2. Compile Hyprcursor .hlc archive
        subprocess.run(
            ["hyprcursor-util", "--create", str(hc_src), "--output", str(hc_out)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
        )
        built_hc = hc_out / f"theme_{name}"

        # 3. Assemble final dual Hyprcursor + Xcursor directory atomically
        stage = ICONS_DIR / f".{name}.tmp"
        if stage.exists():
            shutil.rmtree(stage)
        stage.mkdir(parents=True)

        shutil.copytree(built_hc / "hyprcursors", stage / "hyprcursors")
        shutil.copy2(built_hc / "manifest.hl", stage / "manifest.hl")
        shutil.copytree(xcur_dir, stage / "cursors", symlinks=True)
        (stage / "index.theme").write_text(
            "[Icon Theme]\n"
            f"Name={name}\n"
            f"Comment={display} custom pointer theme\n"
            "Inherits=Bibata-Modern-Classic\n"
        )
        (stage / ".palette-hash").write_text(h + "\n")

        if dest.exists():
            shutil.rmtree(dest)
        stage.rename(dest)

    print(f"[cursors] built {name} ({style}) -> {dest}")
    return dest


def render_preview(out_path: Path) -> None:
    """Render a side-by-side contact sheet of all 3 cursor styles on dark & light strips."""
    themes = sorted((THEME_DIR / "themes").glob("*.conf"))
    show = ["default", "pointer", "text", "crosshair", "move", "grab", "wait", "progress", "not-allowed", "ns-resize", "help"]
    cell = 64
    pad = 16
    w = pad * 2 + len(show) * (cell + 10)
    row_h = cell + 28
    h = pad * 2 + len(themes) * row_h * 2
    canvas = Image.new("RGBA", (w, h), (14, 14, 20, 255))

    y = pad
    for conf_path in themes:
        conf = parse_conf(conf_path)
        style = conf.get("CURSOR_STYLE", conf.get("LOCK", "cyber"))
        svgs = build_svgs(style, conf)
        for bg_col in ((16, 16, 24, 255), (236, 238, 244, 255)):
            strip = Image.new("RGBA", (w - pad * 2, cell + 16), bg_col)
            canvas.paste(strip, (pad, y))
            x = pad + 8
            for cname in show:
                img = render_svg_rgba(svgs[cname][2][0], cell)
                canvas.alpha_composite(img, (x, y + 8))
                x += cell + 10
            y += row_h

    canvas.save(out_path)
    print(f"[cursors] preview saved -> {out_path}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true", help="build all themes in theme/themes/*.conf")
    ap.add_argument("--force", action="store_true", help="rebuild even if palette hash matches")
    ap.add_argument("--preview", type=Path, help="save visual preview PNG of all themes")
    ap.add_argument("conf", nargs="?", type=Path, help="specific theme .conf to build")
    args = ap.parse_args()

    if args.preview:
        render_preview(args.preview)
        return

    if args.all:
        for f in sorted((THEME_DIR / "themes").glob("*.conf")):
            build_theme(f, force=args.force)
    else:
        target = args.conf or (THEME_DIR / "palette.conf")
        build_theme(target, force=args.force)


if __name__ == "__main__":
    main()
