#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  spotify.sh <mode> [cyber|sakura|blackhole|winter|console]
#
#  Feeds the "group/spotify" drawer in waybar:
#    leader    endless loop, one JSON line per second: the chip in the bar
#              ("♫ title // artist") + the themed hover card (tooltip).
#    play      one-shot: play/pause button glyph   (interval 1)
#    progress  one-shot: progress bar + time (spare module, not in the bar now)
#
#  Prints nothing when Spotify isn't running, so the whole widget hides.
#  Colors in the hover card come from theme/out/colors.css (no hex here).
# ──────────────────────────────────────────────────────────────────────
MODE=${1:-leader}
STYLE=${2:-cyber}
COLORS="$HOME/.config/theme/out/colors.css"
SEP=$'\x1f'

color() { sed -n "s/^@define-color $1 \(#[0-9a-fA-F]*\);/\1/p" "$COLORS" | head -1; }
esc()   { local s=${1//&/&amp;}; s=${s//</&lt;}; s=${s//>/&gt;}; printf '%s' "$s"; }
clip()  { local s=$1 n=$2; (( ${#s} > n )) && s="${s:0:n-1}…"; printf '%s' "$s"; }
mmss()  { local t=$(( ${1:-0} / 1000000 )); printf '%d:%02d' $((t / 60)) $((t % 60)); }

# per-theme glyphs: bar fill, bar empty, bar head, chip icon, separator
case $STYLE in
#  CHIP = how many title chars fit in that theme's bar (wide fonts = fewer)
    sakura)    FILL='━' EMPTY='┄' HEAD='✿' ICON='♪' DIV=' · '  SEGS=12 CHIP=16 ;;
    blackhole) FILL='━' EMPTY='┈' HEAD='●' ICON='◉' DIV=' — '  SEGS=12 CHIP=16 ;;
    winter)    FILL='━' EMPTY='┈' HEAD='❄' ICON='󰝚' DIV=' · '  SEGS=12 CHIP=12 ;;
    console)   FILL='▮' EMPTY='▯' HEAD=''  ICON='󰝚' DIV=' - '  SEGS=10 CHIP=8  ;;
    *)         FILL='▰' EMPTY='▱' HEAD=''  ICON='♫' DIV=' // ' SEGS=12 CHIP=14 ;;
esac

# reads Spotify's state into globals; returns 1 if Spotify isn't there
read_state() {
    local raw
    raw=$(playerctl -p spotify metadata --format \
        "{{status}}$SEP{{title}}$SEP{{artist}}$SEP{{album}}$SEP{{position}}$SEP{{mpris:length}}" 2>/dev/null) || return 1
    [[ -n $raw ]] || return 1
    IFS=$SEP read -r STATUS TITLE ARTIST ALBUM POS LEN <<<"$raw"
    [[ $STATUS == Playing || $STATUS == Paused ]] || return 1
    POS=${POS:-0}; LEN=${LEN:-0}
    PCT=0; (( LEN > 0 )) && PCT=$(( POS * 100 / LEN ))
    (( PCT > 100 )) && PCT=100
    CLASS=$([[ $STATUS == Playing ]] && echo playing || echo paused)
}

bar() {
    local n=$(( PCT * SEGS / 100 )) i out=""
    for (( i = 0; i < SEGS; i++ )); do
        if (( i < n )); then out+=$FILL
        elif (( i == n )) && [[ -n $HEAD ]]; then out+=$HEAD
        else out+=$EMPTY; fi
    done
    printf '%s' "$out"
}

emit() {  # text tooltip class percentage
    jq -cn --arg t "$1" --arg tt "$2" --arg c "$3" --argjson p "${4:-0}" \
        '{text: $t, tooltip: $tt, class: $c, alt: $c, percentage: $p}'
}

leader_line() {
    read_state || { echo '{"text": "", "class": "stopped"}'; return; }
    local P S D M title album icon chip
    P=$(color primary); S=$(color secondary); D=$(color fg-dim); M=$(color fg-muted)
    # chip = title only (artist/album live in the hover card) so the bar never overflows
    [[ $STATUS == Paused ]] && icon='‖' || icon=$ICON
    chip=$icon; (( CHIP > 0 )) && chip+=" $(clip "${TITLE%% | *}" "$CHIP")"

    [[ $STYLE == cyber || $STYLE == console ]] && title=${TITLE^^} || title=$TITLE
    album=$ALBUM; [[ $album == "$TITLE" ]] && album=""   # singles repeat the title
    local card
    card="<span size='large' weight='bold' color='$P'>$(esc "$(clip "$title" 40)")</span>"
    card+=$'\n'"<span color='$S'>$(esc "$(clip "$ARTIST" 40)")</span>"
    [[ -n $album ]] && card+="<span color='$M'>$DIV$(esc "$(clip "$album" 30)")</span>"
    card+=$'\n'"<span color='$P'>$(bar)</span>  <span color='$D'>$(mmss "$POS") / $(mmss "$LEN")</span>"
    card+=$'\n'"<span size='small' color='$M'>click play/pause · scroll skip · right-click next</span>"
    emit "$(esc "$chip")" "$card" "$CLASS" "$PCT"
}

case $MODE in
    leader)
        last=""
        while :; do
            line=$(leader_line)
            [[ $line != "$last" ]] && { printf '%s\n' "$line"; last=$line; }
            sleep 1
        done ;;
    play)
        read_state || exit 0
        [[ $STATUS == Playing ]] && g='󰏤' || g='󰐊'
        emit "$g" "play / pause" "$CLASS" "$PCT" ;;
    progress)
        read_state || exit 0
        emit "$(bar) $(mmss "$POS")/$(mmss "$LEN")" "$(mmss "$POS") / $(mmss "$LEN")" "$CLASS" "$PCT" ;;
    *)  echo "usage: $0 leader|play|progress [style]" >&2; exit 1 ;;
esac
