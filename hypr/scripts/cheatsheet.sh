#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  cheatsheet.sh : Super + /  ->  searchable list of every keybind.
#
#  Built LIVE from Hyprland (`hyprctl binds -j`), using the `description`
#  of each bind in hypr/conf/keybinds.lua. Add a bind with a description
#  and it shows up here automatically; nothing to maintain by hand.
#  Type to filter (e.g. "shot", "work", "vol"). Esc / Enter closes.
# ──────────────────────────────────────────────────────────────────────
. ~/.config/hypr/scripts/_rofi_toggle.sh && rofi_toggle cheatsheet || exit 0

# modmask bits -> names (Hyprland/XKB): 64 SUPER, 4 CTRL, 8 ALT, 1 SHIFT
rows=$(hyprctl binds -j | jq -r '
  def mods($m): [ (if ($m/64|floor)%2==1 then "SUPER" else empty end),
                  (if ($m/4 |floor)%2==1 then "CTRL"  else empty end),
                  (if ($m/8 |floor)%2==1 then "ALT"   else empty end),
                  (if  $m      %2==1     then "SHIFT" else empty end) ];
  def keyname($k): ($k | ascii_upcase
      | sub("^MOUSE:272$";"LMB") | sub("^MOUSE:273$";"RMB")
      | sub("^MOUSE_UP$";"SCROLL↑") | sub("^MOUSE_DOWN$";"SCROLL↓")
      | sub("^RETURN$";"ENTER") | sub("^PERIOD$";".") | sub("^SLASH$";"/")
      | sub("^MINUS$";"-") | sub("^EQUAL$";"=") | sub("^SEMICOLON$";";")
      | sub("^APOSTROPHE$";"'"'"'") | sub("^TAB$";"TAB")
      | sub("^XF86LAUNCH1$";"ROG-KEY") | sub("^XF86LAUNCH4$";"FN+F5"));
  .[] | select(.description != "")
      | (.description | split(": ")) as $d
      | [ ($d[0] | ascii_upcase),
          ((mods(.modmask) + [keyname(.key)]) | join("+")),
          ($d[1:] | join(": ")) ]
      | @tsv' | sort -t$'\t' -k1,1 -s)

# collapse the 10 per-number workspace binds into one line each
rows=$(awk -F'\t' '
  $3 ~ /^(Go to|Move window to|Send window to) [0-9]+/ {
      a=$3; sub(/ [0-9]+.*/,"",a); k=$2; sub(/[0-9]+$/,"1-0",k)
      if (seen[a]++) next; $2=k; $3=a " 1-10" (a ~ /Send/ ? " (silent)" : "") }
  { printf "%s\t%s\t%s\n", $1,$2,$3 }' OFS='\t' <<<"$rows")

count=$(wc -l <<<"$rows")
awk -F'\t' '{ printf "%-11s %-28s %s\n", $1, $2, $3 }' <<<"$rows" \
    | rofi -dmenu -i -p "KEYS" -no-custom \
        -mesg "$count BINDS  //  type to filter (e.g. shot, work, vol)  //  ESC closes" \
        -theme-str 'window { width: 980px; } listview { lines: 18; }' >/dev/null
