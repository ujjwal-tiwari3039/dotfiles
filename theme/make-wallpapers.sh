#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  make-wallpapers.sh : draw the active theme's wallpapers from palette.conf.
#  WALL_STYLE=cyber  -> ~/Pictures/Wallpapers/cyber/{grid,scanlines,hud}.png
#  WALL_STYLE=sakura -> ~/Pictures/Wallpapers/sakura/{petals,bokeh}.png
#  WALL_STYLE=winter -> ~/Pictures/Wallpapers/winter/{snowfall,aurora,crystal}.png
#  WALL_STYLE=console -> ~/Pictures/Wallpapers/console/{pixels,buttons,lcd}.png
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

# ════════════════════════ SAKURA DREAM set ════════════════════════════
# petals(): dusk sky, glowing moon, soft hills, falling cherry petals
# bokeh():  dreamy out-of-focus pink / lavender light circles
# Random-looking but repeatable: awk srand(SEED) gives the same layout every run.
petal_draw() {   # $1 count, $2 seed, $3 min size, $4 max size, $5.. colors
    local n=$1 seed=$2 lo=$3 hi=$4; shift 4
    awk -v n="$n" -v seed="$seed" -v W="$W" -v H="$H" -v lo="$lo" -v hi="$hi" -v cols="$*" 'BEGIN {
        srand(seed); nc = split(cols, c, " ")
        for (i = 0; i < n; i++) {
            x = int(rand() * W); y = int(rand() * H); r = lo + rand() * (hi - lo)
            printf "push graphic-context translate %d,%d rotate %d fill %s ", x, y, int(rand() * 360), c[1 + int(rand() * nc)]
            printf "ellipse 0,0 %.1f,%.1f 0,360 pop graphic-context ", r, r * 0.55
        }
    }'
}

petals() {
    local hz=$((H * 72 / 100)) mx=$((W * 72 / 100)) my=$((H * 30 / 100)) mr=$((H / 9))
    local stars; stars=$(awk -v W="$W" -v H="$H" 'BEGIN { srand(7)
        for (i = 0; i < 90; i++) printf "point %d,%d ", int(rand()*W), int(rand()*H*0.6) }')
    magick -size ${W}x${H} "gradient:$C_BG-$C_SURFACE_HI" \
        \( -size ${W}x$((H / 2)) "gradient:none-${C_SECONDARY}55" \) -geometry +0+$((H / 2 - H / 8)) -compose over -composite \
        \( -size ${W}x$((H / 3)) "gradient:none-${C_PRIMARY}66" \) -geometry +0+$((hz - H / 3 + 40)) -compose over -composite \
        -fill "${C_FG}cc" -draw "$stars" \
        \( -size ${W}x${H} xc:none -fill "${C_PRIMARY}" -draw "circle $mx,$my $((mx + mr * 2)),$my" -blur 0x$((mr / 2)) -channel A -evaluate multiply 0.35 +channel \) -compose screen -composite \
        -fill "$C_FG" -draw "circle $mx,$my $((mx + mr)),$my" \
        \( -size ${W}x${H} xc:none -fill "${C_SURFACE}" \
           -draw "path 'M 0,$((hz + 30)) Q $((W / 4)),$((hz - 90)) $((W / 2)),$((hz + 10)) T $W,$((hz - 20)) L $W,$H L 0,$H Z'" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill "${C_BG_ALT}" \
           -draw "path 'M 0,$((hz + 120)) Q $((W / 3)),$((hz + 20)) $((W * 2 / 3)),$((hz + 110)) T $W,$((hz + 70)) L $W,$H L 0,$H Z'" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -draw "$(petal_draw 70 11 4 9 "${C_PRIMARY}99" "${C_FG}66")" -blur 0x2 \) -compose over -composite \
        \( -size ${W}x${H} xc:none -draw "$(petal_draw 45 23 8 15 "$C_PRIMARY" "${C_PRIMARY}dd" "#ffd1e3")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -draw "$(petal_draw 8 5 22 34 "${C_PRIMARY}cc")" -blur 0x6 \) -compose over -composite \
        -font "$FONT" -pointsize 14 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // SAKURA DREAM" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // NIGHT BLOOM" \
        "$OUT/petals.png"
}

bokeh() {
    local big small
    big=$(awk -v W="$W" -v H="$H" -v a="$C_PRIMARY" -v b="$C_SECONDARY" -v c="$C_INFO" 'BEGIN { srand(42); split(a" "b" "c, col, " ")
        for (i = 0; i < 22; i++) { x=int(rand()*W); y=int(rand()*H); r=60+int(rand()*140)
            printf "fill %s55 circle %d,%d %d,%d ", col[1+int(rand()*3)], x, y, x+r, y } }')
    small=$(awk -v W="$W" -v H="$H" -v a="$C_PRIMARY" -v b="$C_FG" 'BEGIN { srand(9); split(a" "b, col, " ")
        for (i = 0; i < 60; i++) { x=int(rand()*W); y=int(rand()*H); r=6+int(rand()*22)
            printf "fill %s88 circle %d,%d %d,%d ", col[1+int(rand()*2)], x, y, x+r, y } }')
    magick -size ${W}x${H} "gradient:$C_SURFACE_HI-$C_BG" \
        \( -size ${W}x${H} xc:none -draw "$big" -blur 0x28 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -draw "$small" -blur 0x5 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -draw "$(petal_draw 30 3 7 13 "$C_PRIMARY" "#ffd1e3")" \) -compose over -composite \
        -font "$FONT" -pointsize 120 -fill "${C_FG}22" -gravity center -annotate +0-10 "sakura" \
        -pointsize 16 -fill "$C_PRIMARY" -annotate +0+70 "~  soft mode  ~" \
        "$OUT/bokeh.png"
}

# ════════════════════════ BLACK HOLE set ══════════════════════════════
# gargantua():   Interstellar-style black hole with lensed photon arch + glowing amber accretion disk
# singularity(): minimalist pitch-black void core with concentric amber/ultraviolet gravity rings
# horizon():     event horizon eclipse rising from the bottom edge beneath deep space stars
starfield() {   # $1 count, $2 seed, $3 max_y_frac, $4.. colors
    local n=$1 seed=$2 yf=$3; shift 3
    awk -v n="$n" -v seed="$seed" -v W="$W" -v H="$H" -v yf="$yf" -v cols="$*" 'BEGIN {
        srand(seed); nc = split(cols, c, " ")
        for (i = 0; i < n; i++) {
            x = int(rand() * W); y = int(rand() * H * yf)
            r = (rand() < 0.85) ? 0.9 : (1.2 + rand() * 1.4)
            printf "fill %s circle %d,%d %.1f,%d ", c[1 + int(rand() * nc)], x, y, x + r, y
        }
    }'
}

gargantua() {
    local cx=$((W / 2)) cy=$((H * 49 / 100)) r=$((H * 15 / 100))
    local sfont; sfont=$(fc-match -f '%{file}' "Space Grotesk:style=Bold")
    local d_outer=$((r * 38 / 10)) d_inner=$((r * 25 / 10))
    magick -size ${W}x${H} "xc:$C_BG" \
        \( -size ${W}x${H} xc:none \
           -fill "${C_INFO}28" -draw "ellipse $cx,$cy $((r * 5)),$((r * 2)) 0,360" \
           -blur 0x120 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none \
           -draw "$(starfield 260 101 1.0 "${C_FG}bb" "${C_FG_DIM}99" "${C_SECONDARY}88" "${C_INFO}88")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_INFO}aa" -strokewidth 16 -draw "circle $cx,$cy $((cx + r + 34)),$cy" \
           -stroke "${C_PRIMARY}dd" -strokewidth 14 -draw "circle $cx,$cy $((cx + r + 14)),$cy" \
           -stroke "${C_SECONDARY}" -strokewidth 5 -draw "circle $cx,$cy $((cx + r + 6)),$cy" \
           -blur 0x18 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_PRIMARY}ee" -strokewidth 7 -draw "circle $cx,$cy $((cx + r + 9)),$cy" \
           -stroke "#fff4e0" -strokewidth 2 -draw "circle $cx,$cy $((cx + r + 3)),$cy" \
           -blur 0x3 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_INFO}99" -strokewidth 30 -draw "push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $d_outer,$((r * 52 / 100)) 180,360 pop graphic-context" \
           -stroke "${C_PRIMARY}" -strokewidth 22 -draw "push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $((r * 33 / 10)),$((r * 40 / 100)) 180,360 pop graphic-context" \
           -stroke "${C_SECONDARY}" -strokewidth 9 -draw "push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $d_inner,$((r * 28 / 100)) 180,360 pop graphic-context" \
           -blur 0x16 \) -compose screen -composite \
        -fill "#000000" -stroke none -draw "circle $cx,$cy $((cx + r)),$cy" \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_PRIMARY}ee" -strokewidth 30 -draw "stroke-linecap round push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $((r * 35 / 10)),$((r * 40 / 100)) 0,180 pop graphic-context" \
           -blur 0x10 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_SECONDARY}" -strokewidth 14 -draw "stroke-linecap round push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $((r * 32 / 10)),$((r * 33 / 100)) 2,178 pop graphic-context" \
           -blur 0x4 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "#fff7eb" -strokewidth 4 -draw "stroke-linecap round push graphic-context translate $cx,$cy rotate -7 ellipse 0,0 $((r * 28 / 10)),$((r * 27 / 100)) 6,174 pop graphic-context" \
           -blur 0x1.5 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "#fff4e0cc" -strokewidth 2 -draw "circle $cx,$cy $((cx + r + 1)),$cy" \
           -blur 0x1 \) -compose screen -composite \
        -font "$sfont" -pointsize 13 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // EVENT HORIZON" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // GARGANTUA" \
        "$OUT/gargantua.png"
}

singularity() {
    local cx=$((W / 2)) cy=$((H / 2)) r=$((H * 17 / 100))
    local sfont; sfont=$(fc-match -f '%{file}' "Space Grotesk:style=Bold")
    magick -size ${W}x${H} "xc:$C_BG" \
        \( -size ${W}x${H} xc:none \
           -draw "$(starfield 220 202 1.0 "${C_FG}99" "${C_FG_DIM}77" "${C_INFO}77")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_INFO}55" -strokewidth 2 -draw "circle $cx,$cy $((cx + r + 180)),$cy" \
           -stroke "${C_INFO}77" -strokewidth 3 -draw "circle $cx,$cy $((cx + r + 110)),$cy" \
           -stroke "${C_PRIMARY}aa" -strokewidth 5 -draw "circle $cx,$cy $((cx + r + 48)),$cy" \
           -stroke "${C_PRIMARY}" -strokewidth 14 -draw "circle $cx,$cy $((cx + r + 10)),$cy" \
           -stroke "${C_SECONDARY}" -strokewidth 4 -draw "circle $cx,$cy $((cx + r + 4)),$cy" \
           \( +clone -blur 0x22 \) -compose screen -composite \) -compose screen -composite \
        -fill "#000000" -stroke none -draw "circle $cx,$cy $((cx + r)),$cy" \
        -fill none -stroke "#fff4e0dd" -strokewidth 2 -draw "circle $cx,$cy $((cx + r + 1)),$cy" \
        -font "$sfont" -pointsize 13 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // SINGULARITY" \
        -gravity southeast -annotate +28+24 "0.000c // EVENT HORIZON" \
        "$OUT/singularity.png"
}

horizon() {
    local cx=$((W / 2)) cy=$((H + H * 36 / 100)) r=$((H * 62 / 100))
    local sfont; sfont=$(fc-match -f '%{file}' "Space Grotesk:style=Bold")
    magick -size ${W}x${H} "xc:$C_BG" \
        \( -size ${W}x${H} xc:none \
           -draw "$(starfield 300 303 0.78 "${C_FG}cc" "${C_FG_DIM}88" "${C_SECONDARY}99" "${C_INFO}99")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_INFO}99" -strokewidth 46 -draw "circle $cx,$cy $((cx + r + 32)),$cy" \
           -stroke "${C_PRIMARY}" -strokewidth 28 -draw "circle $cx,$cy $((cx + r + 12)),$cy" \
           -stroke "${C_SECONDARY}" -strokewidth 10 -draw "circle $cx,$cy $((cx + r + 4)),$cy" \
           -blur 0x24 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_SECONDARY}" -strokewidth 5 -draw "circle $cx,$cy $((cx + r + 3)),$cy" \
           -stroke "#fff7eb" -strokewidth 2 -draw "circle $cx,$cy $((cx + r + 1)),$cy" \
           -blur 0x2 \) -compose screen -composite \
        -fill "#000000" -stroke none -draw "circle $cx,$cy $((cx + r)),$cy" \
        -font "$sfont" -pointsize 13 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // BLACK HOLE" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // DEEP VOID" \
        "$OUT/horizon.png"
}

# ════════════════════════ WINTER FROST set ════════════════════════════
# snowfall(): polar night, aurora over snowy mountains, layered falling snow
# aurora():   big aurora curtains over a frozen lake and a pine-tree treeline
# crystal():  giant soft ice-crystal snowflakes drifting on a frosted gradient
snow_draw() {   # $1 count, $2 seed, $3 min r, $4 max r, $5 max_y_frac, $6.. colors
    local n=$1 seed=$2 lo=$3 hi=$4 yf=$5; shift 5
    awk -v n="$n" -v seed="$seed" -v W="$W" -v H="$H" -v lo="$lo" -v hi="$hi" -v yf="$yf" -v cols="$*" 'BEGIN {
        srand(seed); nc = split(cols, c, " ")
        for (i = 0; i < n; i++) {
            x = int(rand() * W); y = int(rand() * H * yf); r = lo + rand() * (hi - lo)
            printf "fill %s circle %d,%d %.1f,%d ", c[1 + int(rand() * nc)], x, y, x + r, y
        }
    }'
}
ridge() {   # $1 seed, $2 base y, $3 amplitude, $4 step px -> closed jagged mountain path
    awk -v seed="$1" -v base="$2" -v amp="$3" -v step="$4" -v W="$W" -v H="$H" 'BEGIN {
        srand(seed); y = base; printf "path '\''M 0,%d ", H
        for (x = 0; x <= W + step; x += step) {
            y += (rand() - 0.5) * amp; if (y < base - amp * 2) y = base - amp * 2; if (y > base + amp) y = base + amp
            printf "L %d,%d ", x, y
        }
        printf "L %d,%d Z'\'' ", W, H
    }'
}
pines() {   # $1 count, $2 seed, $3 base y, $4 min h, $5 max h -> stacked-triangle pine trees
    awk -v n="$1" -v seed="$2" -v base="$3" -v lo="$4" -v hi="$5" -v W="$W" 'BEGIN {
        srand(seed)
        for (i = 0; i < n; i++) {
            x = int(rand() * W); h = lo + rand() * (hi - lo); b = base + rand() * 30; w = h * 0.36
            for (k = 0; k < 3; k++) {
                top = b - h + k * h * 0.26; bot = b - h * 0.42 + k * h * 0.21; ww = w * (0.55 + k * 0.28)
                printf "polygon %d,%d %d,%d %d,%d ", x, top, x - ww, bot, x + ww, bot
            }
            printf "rectangle %d,%d %d,%d ", x - h * 0.03, b - h * 0.2, x + h * 0.03, b
        }
    }'
}
aurora_band() {   # $1 y center, $2 amplitude, $3 phase -> wavy aurora stroke
    awk -v yc="$1" -v amp="$2" -v ph="$3" -v W="$W" 'BEGIN {
        printf "path '\''M -50,%d ", yc
        for (x = -50; x <= W + 50; x += 40) printf "L %d,%d ", x, yc + sin(x / 260 + ph) * amp + sin(x / 97 + ph * 2) * amp * 0.25
        printf "'\'' "
    }'
}
flake_draw() {   # $1 cx, $2 cy, $3 r, $4 rotation -> six-armed snowflake lines
    awk -v cx="$1" -v cy="$2" -v r="$3" -v rot="$4" 'BEGIN {
        pi = atan2(0, -1)
        for (i = 0; i < 6; i++) {
            a = (rot + i * 60) * pi / 180; ca = cos(a); sa = sin(a)
            printf "line %d,%d %d,%d ", cx, cy, cx + ca * r, cy + sa * r
            split("0.42 0.27 0.62 0.70 0.18 0.86", t, " ")
            for (j = 0; j < 2; j++) {
                d = t[1 + j * 3]; bw = t[2 + j * 3]; bl = t[3 + j * 3]
                bx = cx + ca * r * d; by = cy + sa * r * d
                for (s = -1; s <= 1; s += 2) {
                    ex = ca * r * bl - s * sa * r * bw; ey = sa * r * bl + s * ca * r * bw
                    printf "line %d,%d %d,%d ", bx, by, cx + ex, cy + ey
                }
            }
        }
    }'
}

snowfall() {
    local wfont; wfont=$(fc-match -f '%{file}' "Readex Pro:style=SemiBold")
    magick -size ${W}x${H} "gradient:$C_BG-$C_SURFACE_HI" \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(starfield 160 61 0.5 "${C_FG}aa" "${C_FG_DIM}88" "${C_PRIMARY}88")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill none -stroke "${C_SECONDARY}66" -strokewidth 90 -draw "$(aurora_band $((H * 22 / 100)) 60 0.4)" \
           -stroke "${C_INFO}44" -strokewidth 70 -draw "$(aurora_band $((H * 15 / 100)) 50 1.7)" -blur 0x40 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none -stroke "${C_SECONDARY}88" -strokewidth 6 -draw "$(aurora_band $((H * 24 / 100)) 60 0.4)" -blur 0x8 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -stroke none -fill "${C_BORDER}" -draw "$(ridge 3 $((H * 58 / 100)) 70 48)" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -fill "${C_FG_MUTED}" -draw "$(ridge 5 $((H * 66 / 100)) 50 40)" \
           \( -size ${W}x${H} "gradient:${C_FG}-none" \) -compose atop -composite -channel A -evaluate multiply 0.55 +channel \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -fill "${C_SURFACE}" -draw "$(ridge 11 $((H * 76 / 100)) 34 36)" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -fill "${C_BG_ALT}" -draw "$(pines 34 17 $((H * 86 / 100)) 90 190)" \) -compose over -composite \
        \( -size ${W}x$((H / 7)) "gradient:${C_FG_DIM}55-${C_FG}88" \) -geometry +0+$((H * 6 / 7)) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(snow_draw 420 31 1 2.2 1.0 "${C_FG}99" "${C_PRIMARY}88")" -blur 0x0.6 \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(snow_draw 140 37 2.5 4.5 1.0 "${C_FG}dd" "${C_FG}bb")" -blur 0x1 \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(snow_draw 22 41 9 18 1.0 "${C_FG}77")" -blur 0x7 \) -compose screen -composite \
        -font "$wfont" -pointsize 13 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // WINTER FROST" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // SNOWFALL" \
        "$OUT/snowfall.png"
}

aurora() {
    local wfont; wfont=$(fc-match -f '%{file}' "Readex Pro:style=SemiBold")
    local lake=$((H * 70 / 100))
    magick -size ${W}x${H} "gradient:$C_BG-$C_BG_ALT" \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(starfield 260 71 0.7 "${C_FG}cc" "${C_FG_DIM}88" "${C_INFO}88")" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_SECONDARY}77" -strokewidth 160 -draw "$(aurora_band $((H * 30 / 100)) 90 0.0)" \
           -stroke "${C_PRIMARY}55" -strokewidth 110 -draw "$(aurora_band $((H * 20 / 100)) 70 2.2)" \
           -stroke "${C_INFO}55" -strokewidth 120 -draw "$(aurora_band $((H * 12 / 100)) 60 4.1)" -blur 0x55 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none \
           -stroke "${C_SECONDARY}aa" -strokewidth 4 -draw "$(aurora_band $((H * 33 / 100)) 90 0.0)" \
           -stroke "${C_PRIMARY}77" -strokewidth 3 -draw "$(aurora_band $((H * 22 / 100)) 70 2.2)" -blur 0x6 \) -compose screen -composite \
        \( +clone -crop ${W}x${lake}+0+0 +repage -flip -resize ${W}x$((H - lake))! -blur 0x6 -channel A -evaluate multiply 0.45 +channel \) \
           -geometry +0+${lake} -compose over -composite \
        -fill "${C_BG}aa" -draw "rectangle 0,$lake $W,$H" \
        -stroke "${C_FG_DIM}44" -strokewidth 1 -draw "$(awk -v W="$W" -v H="$H" -v l="$lake" 'BEGIN { srand(5)
            for (i = 0; i < 40; i++) { y = l + 20 + rand() * (H - l - 30); x = rand() * W; printf "line %d,%d %d,%d ", x, y, x + 60 + rand() * 260, y } }')" -stroke none \
        \( -size ${W}x${H} xc:none -stroke none -fill "#03060c" -draw "$(pines 60 23 $((lake + 6)) 70 210)" -draw "rectangle 0,$((lake - 4)) $W,$((lake + 8))" \) -compose over -composite \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(snow_draw 160 53 1 2.4 1.0 "${C_FG}aa")" -blur 0x0.6 \) -compose over -composite \
        -font "$wfont" -pointsize 13 -fill "$C_FG_DIM" -stroke none \
        -gravity southwest -annotate +28+24 "SUGRX // WINTER FROST" \
        -gravity southeast -annotate +28+24 "$(date +%Y) // NORTHERN LIGHTS" \
        "$OUT/aurora.png"
}

crystal() {
    local wfont; wfont=$(fc-match -f '%{file}' "Readex Pro:style=Light")
    local flakes="" i
    # big soft flakes: cx cy r rot
    for f in "$((W * 18 / 100)) $((H * 28 / 100)) 210 8" "$((W * 80 / 100)) $((H * 70 / 100)) 300 22" \
             "$((W * 62 / 100)) $((H * 18 / 100)) 110 40" "$((W * 30 / 100)) $((H * 80 / 100)) 140 15" \
             "$((W * 92 / 100)) $((H * 12 / 100)) 80 33"; do
        flakes+="$(flake_draw $f) "
    done
    magick -size ${W}x${H} "gradient:$C_SURFACE_HI-$C_BG" \
        \( -size ${W}x${H} xc:none -stroke none -fill "${C_PRIMARY}33" -draw "circle $((W / 2)),$((H / 2)) $((W / 2 + H / 2)),$((H / 2))" -blur 0x160 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none -stroke "${C_PRIMARY}" -strokewidth 14 -draw "stroke-linecap round $flakes" -blur 0x14 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -fill none -stroke "${C_FG}cc" -strokewidth 4 -draw "$flakes" -blur 0x1.2 \) -compose screen -composite \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(snow_draw 90 83 1.5 3.5 1.0 "${C_FG}aa" "${C_SECONDARY}88")" -blur 0x1 \) -compose screen -composite \
        -stroke none -font "$wfont" -pointsize 110 -fill "${C_FG}30" -gravity center -annotate +0-10 "winter" \
        -pointsize 22 -fill "$C_PRIMARY" -annotate +0+70 "·   stay frosty   ·" \
        "$OUT/crystal.png"
}

# ════════════════════════ MINT CONSOLE set ════════════════════════════
# pixels():  original 8-bit landscape: pixel hills, clouds, coins, hearts, stars
# buttons(): confetti pattern of D-pads and candy buttons on dark teal plastic
# lcd():     glowing mint LCD with scanlines and a blinking "PRESS START" look
sprite() {   # $1 x, $2 y, $3 pixel size, $4 color, $5 rows ("01110,11111,...")
    awk -v X="$1" -v Y="$2" -v P="$3" -v c="$4" -v rows="$5" 'BEGIN {
        n = split(rows, r, ","); printf "fill %s ", c
        for (j = 1; j <= n; j++) for (i = 1; i <= length(r[j]); i++)
            if (substr(r[j], i, 1) == "1") printf "rectangle %d,%d %d,%d ", X + (i - 1) * P, Y + (j - 1) * P, X + i * P - 1, Y + j * P - 1
    }'
}
HEART="0110110,1111111,1111111,0111110,0011100,0001000"
STAR="0001000,0001000,1111111,0111110,0011100,0110110,1100011"
COIN="0011100,0111110,1110111,1110111,1110111,0111110,0011100"
CLOUD="0001110000,0011111000,0111111110,1111111111"

pixels() {
    local P=12 g="" i
    local hz=$((H * 66 / 100))
    # stepped pixel hills (two layers)
    local hills1 hills2
    hills1=$(awk -v W="$W" -v H="$H" -v base="$((H * 70 / 100))" -v P=24 'BEGIN { srand(4)
        for (x = 0; x < W; x += P) { y = base - int((sin(x / 210) * 70 + sin(x / 83) * 22) / P) * P; printf "rectangle %d,%d %d,%d ", x, y, x + P - 1, H } }')
    hills2=$(awk -v W="$W" -v H="$H" -v base="$((H * 80 / 100))" -v P=24 'BEGIN {
        for (x = 0; x < W; x += P) { y = base - int((sin(x / 150 + 2) * 50 + sin(x / 61) * 16) / P) * P; printf "rectangle %d,%d %d,%d ", x, y, x + P - 1, H } }')
    # pixel grid floor
    for i in $(seq 0 48 $W); do g+="line $i,$((H * 88 / 100)) $i,$H "; done
    magick -size ${W}x${H} "gradient:$C_BG-$C_SURFACE_HI" \
        -stroke none -draw "$(starfield 120 13 0.55 "${C_FG}99" "${C_PRIMARY}88")" \
        -draw "$(sprite 160 120 14 "${C_FG}dd" "$CLOUD") $(sprite 1250 90 12 "${C_FG}bb" "$CLOUD") $(sprite 820 210 10 "${C_FG}99" "$CLOUD") $(sprite 1600 260 9 "${C_FG}88" "$CLOUD")" \
        -fill "$C_SURFACE_HI" -draw "$hills1" \
        -fill "$C_PRIMARY" -draw "$hills2" \
        -fill "$C_BG_ALT" -draw "rectangle 0,$((H * 88 / 100)) $W,$H" \
        -stroke "${C_PRIMARY}44" -strokewidth 2 -draw "$g" -stroke none \
        -draw "$(for i in 0 1 2 3 4; do sprite $((620 + i * 110)) $((H * 44 / 100 + (i % 2) * 30)) 9 "$C_SECONDARY" "$COIN"; done)" \
        -draw "$(sprite 340 $((H * 40 / 100)) 12 "$C_CRIT" "$HEART") $(sprite 1500 $((H * 36 / 100)) 12 "$C_OK" "$STAR") $(sprite 1180 $((H * 52 / 100)) 10 "$C_INFO" "$HEART")" \
        \( -size ${W}x${H} xc:none -stroke none -draw "$(sprite 340 $((H * 40 / 100)) 12 "$C_CRIT" "$HEART") $(sprite 1500 $((H * 36 / 100)) 12 "$C_OK" "$STAR")" -blur 0x14 \) -compose screen -composite \
        -font "$FONT" -pointsize 14 -fill "$C_FG_DIM" \
        -gravity southwest -annotate +28+24 "SUGRX // MINT CONSOLE" \
        -gravity southeast -annotate +28+24 "1UP x3  ·  WORLD 1-1" \
        "$OUT/pixels.png"
}

buttons() {
    local shapes
    shapes=$(awk -v W="$W" -v H="$H" -v y="$C_SECONDARY" -v r="$C_CRIT" -v b="$C_INFO" -v g="$C_OK" -v m="$C_PRIMARY" 'BEGIN {
        srand(77); split(y" "r" "b" "g" "m, col, " ")
        for (gy = 60; gy < H; gy += 150) for (gx = 60; gx < W; gx += 150) {
            x = gx + (rand() - 0.5) * 80; yy = gy + (rand() - 0.5) * 80; k = int(rand() * 3); c = col[1 + int(rand() * 5)]
            if (k == 0) { s = 26 + rand() * 14; w = s * 0.42
                printf "push graphic-context translate %d,%d rotate %d fill %s ", x, yy, int(rand() * 4) * 22, y
                printf "roundrectangle %d,%d %d,%d 6,6 roundrectangle %d,%d %d,%d 6,6 pop graphic-context ", -s, -w, s, w, -w, -s, w, s }
            else if (k == 1) { rr = 14 + rand() * 16; printf "fill %s circle %d,%d %d,%d ", c, x, yy, x + rr, yy }
            else { rr = 18 + rand() * 12; printf "fill %s roundrectangle %d,%d %d,%d 10,10 ", c, x - rr, yy - rr * 0.45, x + rr, yy + rr * 0.45 }
        } }')
    magick -size ${W}x${H} "gradient:$C_SURFACE-$C_BG" \
        \( -size ${W}x${H} xc:none -stroke none -draw "$shapes" -channel A -evaluate multiply 0.9 +channel \
           \( +clone -background "#000000" -shadow 70x3+0+6 \) +swap -background none -layers merge +repage \) -compose over -composite \
        \( -size ${W}x${H} xc:none -fill "${C_BG}cc" -draw "roundrectangle $((W / 2 - 330)),$((H / 2 - 90)) $((W / 2 + 330)),$((H / 2 + 90)) 40,40" \) -compose over -composite \
        -font "$FONT" -pointsize 84 -fill "$C_FG" -gravity center -annotate +0-14 "PLAYER 1" \
        -pointsize 22 -fill "$C_SECONDARY" -annotate +0+50 "▶  ready  ◀" \
        "$OUT/buttons.png"
}

lcd() {
    magick -size ${W}x${H} "xc:$C_FG" \
        \( -size 4x4 xc:none -fill "${C_PRIMARY}55" -draw "rectangle 0,0 3,0" -write mpr:scan +delete \) \
        \( -size ${W}x${H} tile:mpr:scan \) -compose multiply -composite \
        \( -size ${W}x${H} radial-gradient:none-"${C_SURFACE}aa" \) -compose over -composite \
        -font "$FONT" -pointsize 150 -fill "$C_SURFACE" -gravity center -annotate +0-60 "PRESS START" \
        -pointsize 30 -fill "$C_SURFACE_HI" -annotate +0+70 "LIVES x3        SCORE 000000        COINS x05" \
        -draw "$(sprite $((W / 2 - 63)) $((H / 2 + 140)) 18 "$C_SURFACE_HI" "$HEART")" \
        "$OUT/lcd.png"
}

case ${C_WALL_STYLE:-cyber} in
    sakura)    OUT="$HOME/Pictures/Wallpapers/sakura"; mkdir -p "$OUT"; petals; bokeh ;;
    blackhole) OUT="$HOME/Pictures/Wallpapers/blackhole"; mkdir -p "$OUT"; gargantua; singularity; horizon ;;
    winter)    OUT="$HOME/Pictures/Wallpapers/winter"; mkdir -p "$OUT"; snowfall; aurora; crystal ;;
    console)   OUT="$HOME/Pictures/Wallpapers/console"; mkdir -p "$OUT"; pixels; buttons; lcd ;;
    *)         grid; scanlines; hud ;;
esac
echo "[wallpapers] $OUT: $(ls "$OUT" | tr '\n' ' ')"
