#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  make-wallpapers.sh : draw 3 cyber wallpapers from palette.conf.
#  Output: ~/Pictures/Wallpapers/cyber/{grid,scanlines,hud}.png
#  Run by build.sh, so re-theming the palette re-themes these too.
#
#  ImageMagick basics used here:
#    magick -size WxH xc:COLOR       blank canvas filled with COLOR
#    -draw "line x1,y1 x2,y2"        draw primitives
#    ( ... ) -compose screen         layer a blurred copy on top = glow
# ──────────────────────────────────────────────────────────────────────
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$DIR/out/colors.sh"                         # C_BG, C_PRIMARY, ...

W=${WALL_W:-1920}; H=${WALL_H:-1200}
OUT="$HOME/Pictures/Wallpapers/cyber"
FONT=$(fc-match -f '%{file}' "JetBrainsMono Nerd Font:style=ExtraBold")
mkdir -p "$OUT"

# ── 1. GRID: synthwave perspective floor + striped sun ────────────────
grid() {
    local hz=$((H * 55 / 100))                 # horizon line
    local vx=$((W / 2))                        # vanishing point x
    local d=""
    # horizontal floor lines, spaced wider as they come closer (perspective)
    for i in $(seq 3 22); do   # start at 3: avoids a smear at the horizon
        local y=$(( hz + (H - hz) * i * i / 484 ))
        d+="line 0,$y $W,$y "
    done
    # vertical lines converging on the vanishing point
    for i in $(seq -24 24); do
        d+="line $vx,$hz $(( vx + i * W / 12 )),$H "
    done

    local sun=$((H / 5)); local sy=$((hz - sun / 3)); local sd=$((sun * 2))
    # sun = vertical gradient (magenta -> orange) cut into a circle by an alpha mask
    magick -size ${W}x${H} "gradient:$C_BG-$C_BG_ALT" \
        \( -size ${sd}x${sd} "gradient:$C_SECONDARY-$C_WARN" \
           \( -size ${sd}x${sd} xc:black -fill white -draw "circle $sun,$sun $sun,0" \) \
           -alpha off -compose copy_opacity -composite \) \
        -geometry +$((vx - sun))+$((sy - sun)) -compose over -composite \
        -fill "$C_BG" -draw "$(for k in 0 1 2 3 4 5; do
                y=$(( sy - sun/8 + k * sun / 6 )); echo -n "rectangle 0,$y $W,$(( y + 2 + k * 2 )) "; done)" \
        -fill "$C_BG" -draw "rectangle 0,$hz $W,$H" \
        \( -size ${W}x${H} xc:none -stroke "$C_PRIMARY" -strokewidth 2 -draw "$d" \
           \( +clone -blur 0x6 \) -compose screen -composite \) -compose over -composite \
        -stroke "$C_PRIMARY" -strokewidth 3 -draw "line 0,$hz $W,$hz" \
        -font "$FONT" -pointsize 14 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // CYBER MACHINE" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // GRID.SYS" \
        "$OUT/grid.png"
}

# ── 2. SCANLINES: dot matrix + CRT lines + vignette ───────────────────
scanlines() {
    magick -size ${W}x${H} "xc:$C_BG" \
        \( -size 16x16 xc:none -fill "$C_FG_MUTED" -draw "point 8,8" \
           -write mpr:dot +delete \) \
        \( -size ${W}x${H} tile:mpr:dot \) -compose over -composite \
        \( -size 1x3 xc:none -fill "#00000066" -draw "point 0,0" \
           -write mpr:scan +delete \) \
        \( -size ${W}x${H} tile:mpr:scan \) -compose over -composite \
        \( -size ${W}x${H} radial-gradient:none-"$C_BG" \) -compose over -composite \
        -font "$FONT" -pointsize 160 -fill "${C_PRIMARY}14" -gravity center -annotate +0-20 "SUGRX" \
        -pointsize 18 -fill "$C_PRIMARY" -annotate +0+90 "[ SYSTEM ONLINE ]" \
        -pointsize 13 -fill "$C_FG_MUTED" -gravity northwest -annotate +28+48 "MEM 0x7FFE // NODE eDP-1 // ${W}x${H}" \
        "$OUT/scanlines.png"
}

# ── 3. HUD: corner brackets, crosshair, ruler ticks ───────────────────
hud() {
    local m=40 L=90 cx=$((W/2)) cy=$((H/2)) d=""
    # corner brackets
    d+="line $m,$m $((m+L)),$m line $m,$m $m,$((m+L)) "
    d+="line $((W-m)),$m $((W-m-L)),$m line $((W-m)),$m $((W-m)),$((m+L)) "
    d+="line $m,$((H-m)) $((m+L)),$((H-m)) line $m,$((H-m)) $m,$((H-m-L)) "
    d+="line $((W-m)),$((H-m)) $((W-m-L)),$((H-m)) line $((W-m)),$((H-m)) $((W-m)),$((H-m-L)) "
    # crosshair with a gap in the middle
    d+="line $((cx-120)),$cy $((cx-20)),$cy line $((cx+20)),$cy $((cx+120)),$cy "
    d+="line $cx,$((cy-120)) $cx,$((cy-20)) line $cx,$((cy+20)) $cx,$((cy+120)) "
    # ruler ticks along the bottom
    local t=""
    for x in $(seq $((m+L+20)) 24 $((W-m-L-20))); do
        if (( (x - m) % 120 == 0 )); then t+="line $x,$((H-m)) $x,$((H-m-12)) "; else t+="line $x,$((H-m)) $x,$((H-m-5)) "; fi
    done
    magick -size ${W}x${H} "xc:$C_BG" \
        \( -size ${W}x${H} xc:none -fill none -stroke "$C_PRIMARY" -strokewidth 2 -draw "$d" \
           -stroke "$C_FG_MUTED" -strokewidth 1 -draw "$t" \
           -stroke "$C_SECONDARY" -strokewidth 1 -draw "circle $cx,$cy $((cx+160)),$cy" \
           \( +clone -blur 0x4 \) -compose screen -composite \) -compose over -composite \
        -font "$FONT" -stroke none -pointsize 13 \
        -fill "$C_PRIMARY" -gravity northwest -annotate +$((m+8))+$((m+14)) "◢◤ SUGRX" \
        -fill "$C_FG_MUTED" -gravity northeast -annotate +$((m+8))+$((m+14)) "TARGET LOCK // 00.000" \
        -fill "$C_OK" -gravity southwest -annotate +$((m+8))+$((m+22)) "STATUS: NOMINAL" \
        "$OUT/hud.png"
}

grid; scanlines; hud
echo "[wallpapers] $OUT: $(ls "$OUT" | tr '\n' ' ')"
