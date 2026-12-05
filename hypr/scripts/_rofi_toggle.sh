# Sourced by rofi-based scripts:
#   rofi_toggle <menu-id>
# Returns 1 (caller should exit 0) if the SAME menu was already open (toggle off).
# Returns 0 if no rofi was open, or after closing a DIFFERENT rofi menu so the new one opens immediately.
rofi_toggle() {
    local id=$1
    local tag="${XDG_RUNTIME_DIR:-/tmp}/rofi.active"
    if pgrep -x rofi >/dev/null; then
        local cur
        cur=$(cat "$tag" 2>/dev/null)
        pkill -x rofi
        if [[ $cur == "$id" ]]; then
            rm -f "$tag"
            return 1
        fi
        for _ in 1 2 3 4 5 6; do
            pgrep -x rofi >/dev/null || break
            sleep 0.03
        done
    fi
    printf '%s\n' "$id" > "$tag"
    return 0
}
