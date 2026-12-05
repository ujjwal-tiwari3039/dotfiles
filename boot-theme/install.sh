#!/usr/bin/env bash
# ──────────────────────────────────────────────────────────────────────
#  boot-theme/install.sh        sudo ./install.sh            install / update
#                               sudo ./install.sh --uninstall  back to stock
#
#  1. GRUB  : installs GRUB next to systemd-boot (both stay on the EFI
#             partition) and makes it the first boot entry. Its menu
#             chainloads your existing kernel image (UKI), so the kernel
#             command line still comes from /etc/kernel/cmdline.
#  2. Plymouth : cyber-rog splash while Linux boots. Adds the NVIDIA
#             modules + plymouth hook to the initramfs, "quiet splash" to
#             the kernel command line, and rebuilds the UKI.
#
#  Backups of every edited file: /etc/cyber-boot-backup/
#  If GRUB ever fails: open the BIOS boot menu (Esc / F8 at the ROG logo)
#  and pick "Linux Boot Manager" = systemd-boot, exactly as before.
# ──────────────────────────────────────────────────────────────────────
set -euo pipefail
[[ $EUID == 0 ]] || { echo "run with sudo: sudo $0 $*"; exit 1; }
cd "$(dirname "$(readlink -f "$0")")"

ESP=/boot
BK=/etc/cyber-boot-backup
UKI=/EFI/Linux/arch-linux.efi
PARAMS="quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0"
NVMODS="nvidia nvidia_modeset nvidia_uvm nvidia_drm"
cy=$'\e[1;36m'; mg=$'\e[1;35m'; rd=$'\e[1;31m'; rs=$'\e[0m'
step() { echo "${cy}◢◤ $*${rs}"; }

if [[ ${1:-} == --uninstall ]]; then
    step "removing GRUB boot entry"
    for n in $(efibootmgr | awk '/\* GRUB/{print substr($1,5,4)}'); do efibootmgr -q -b "$n" -B; done
    rm -rf "$ESP/EFI/GRUB" "$ESP/grub"
    step "restoring kernel cmdline + mkinitcpio.conf"
    [[ -f $BK/cmdline ]]        && cp "$BK/cmdline" /etc/kernel/cmdline
    [[ -f $BK/mkinitcpio.conf ]] && cp "$BK/mkinitcpio.conf" /etc/mkinitcpio.conf
    rm -rf /usr/share/plymouth/themes/cyber-rog
    step "rebuilding kernel image"
    mkinitcpio -P
    step "done: systemd-boot is the boot menu again (packages grub/plymouth left installed)"
    exit 0
fi

[[ -f out/grub/cyber-rog/theme.txt ]] || { echo "run ./build.sh first (as your user)"; exit 1; }
[[ -f $ESP$UKI ]] || { echo "${rd}kernel image $ESP$UKI not found; aborting${rs}"; exit 1; }

step "backups -> $BK"
mkdir -p "$BK"
[[ -f $BK/cmdline ]]         || cp /etc/kernel/cmdline "$BK/cmdline"
[[ -f $BK/mkinitcpio.conf ]] || cp /etc/mkinitcpio.conf "$BK/mkinitcpio.conf"
efibootmgr > "$BK/efibootmgr-before.txt"

step "packages: grub efibootmgr plymouth"
pacman -S --needed --noconfirm grub efibootmgr plymouth

# ── GRUB ──────────────────────────────────────────────────────────────
step "installing GRUB to the EFI partition (systemd-boot stays)"
grub-install --target=x86_64-efi --efi-directory="$ESP" --boot-directory="$ESP" --bootloader-id=GRUB

step "theme + fonts"
T=$ESP/grub/themes/cyber-rog
rm -rf "$T"; mkdir -p "$T/fonts"
cp -r out/grub/cyber-rog/. "$T/"
FONT=$(fc-match -f '%{file}' 'JetBrainsMono Nerd Font Mono:bold')
for s in 16 20; do grub-mkfont -s "$s" -n "Cyber $s" -o "$T/fonts/cyber-$s.pf2" "$FONT"; done

uuid=$(findmnt -no UUID "$ESP")
fallback=""
[[ -f $ESP/EFI/Linux/arch-linux-fallback.efi ]] && fallback='
menuentry "ARCH LINUX  //  FALLBACK" --class arch {
    chainloader /EFI/Linux/arch-linux-fallback.efi
}'
cat > "$ESP/grub/grub.cfg" <<EOF
# CYBER MACHINE // grub.cfg (written by ~/.config/boot-theme/install.sh, not grub-mkconfig)
search --no-floppy --fs-uuid --set=root $uuid
insmod part_gpt
insmod fat
insmod all_video
insmod gfxterm
insmod png
insmod chain
set gfxmode=1920x1200,auto
set gfxpayload=keep
terminal_output gfxterm
loadfont /grub/themes/cyber-rog/fonts/cyber-16.pf2
loadfont /grub/themes/cyber-rog/fonts/cyber-20.pf2
set theme=/grub/themes/cyber-rog/theme.txt
set default=0
set timeout=5
set timeout_style=menu

menuentry "ARCH LINUX  //  CYBER MACHINE" --class arch {
    chainloader $UKI
}$fallback
menuentry "SYSTEMD-BOOT  //  OLD MENU" --class efi {
    chainloader /EFI/systemd/systemd-bootx64.efi
}
menuentry "UEFI FIRMWARE  //  BIOS SETUP" --class efi {
    fwsetup
}
menuentry "REBOOT" --class restart {
    reboot
}
menuentry "POWER OFF" --class shutdown {
    halt
}
EOF

# ── Plymouth ──────────────────────────────────────────────────────────
step "plymouth theme"
rm -rf /usr/share/plymouth/themes/cyber-rog
cp -r out/plymouth/cyber-rog /usr/share/plymouth/themes/

step "initramfs: NVIDIA early KMS + plymouth hook"
c=/etc/mkinitcpio.conf
for m in $NVMODS; do
    grep -qE "^MODULES=\(.*\b$m\b" "$c" || sed -i -E "s/^MODULES=\((.*)\)/MODULES=(\1 $m)/; s/^MODULES=\( /MODULES=(/" "$c"
done
grep -qE '^HOOKS=\(.*\bplymouth\b' "$c" || sed -i -E 's/^(HOOKS=\(.*\bkms)\b/\1 plymouth/' "$c"
grep -E '^(MODULES|HOOKS)=' "$c"

step "kernel cmdline: $PARAMS"
for p in $PARAMS; do grep -qw -- "$p" /etc/kernel/cmdline || sed -i "1s/\$/ $p/" /etc/kernel/cmdline; done
cat /etc/kernel/cmdline

plymouth-set-default-theme cyber-rog
step "rebuilding kernel image (UKI), takes a minute"
mkinitcpio -P

# ── check ─────────────────────────────────────────────────────────────
step "check"
ok=1
[[ -f $ESP/EFI/GRUB/grubx64.efi ]] && echo "  ✓ GRUB installed"            || { echo "  ${rd}✗ GRUB missing${rs}"; ok=0; }
[[ -f $ESP$UKI ]]                    && echo "  ✓ kernel image $(du -h "$ESP$UKI" | cut -f1)" || { echo "  ${rd}✗ kernel image missing${rs}"; ok=0; }
efibootmgr | grep -q '\* GRUB'       && echo "  ✓ boot order: $(efibootmgr | awk -F': ' '/BootOrder/{print $2}') (GRUB first)" || ok=0
efibootmgr | grep -q 'Linux Boot Manager' && echo "  ✓ systemd-boot kept as backup entry"
echo "  ✓ EFI partition free: $(df -h --output=avail "$ESP" | tail -1 | tr -d ' ')"
(( ok )) && echo "${mg}◢◤ DONE. Reboot to see it.${rs}" || echo "${rd}something is off: don't reboot yet, run: sudo $0 --uninstall${rs}"
