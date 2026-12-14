#!/usr/bin/env bash
set -e

DESKTOP="${1:-xfce}" # Pass 'xfce' or 'lxqt'
MIRROR="https://slackware.uk"

# 1. Install host tools (works on Debian, Ubuntu, and Chromebook Linux/Crostini)
sudo apt-get update
sudo apt-get install -y squashfs-tools xorriso syslinux isolinux qemu-system-x86 curl tar xz-utils zstd

mkdir -p cache_pkgs iso_build/slacked/base
[ -s cache_pkgs/FILE_LIST ] || curl -fsSL "${MIRROR}/FILE_LIST" -o cache_pkgs/FILE_LIST

pack_mod() {
  local name="$1"; shift
  local stage="stage_${name}"
  rm -rf "$stage" && mkdir -p "$stage"
  for pkg in "$@"; do
    REL=$(grep -E "/${pkg}-[0-9][^/]*\.txz$" cache_pkgs/FILE_LIST | awk '{print $NF}' | sed 's|^\./||' | head -n 1)
    if [ -n "$REL" ]; then
      FILE="cache_pkgs/$(basename "$REL")"
      [ -s "$FILE" ] || curl -fsSL "${MIRROR}/${REL}" -o "$FILE"
      tar -xf "$FILE" -C "$stage"
    fi
  done
  mksquashfs "$stage" "iso_build/slacked/base/${name}.xzm" -comp zstd -noappend
}

# 2. Pack core modules from precompiled Slackware binaries
pack_mod "000-kernel" kernel-modules kernel-firmware
pack_mod "001-core" aaa_base aaa_libraries aaa_glibc-solibs bash coreutils util-linux procps-ng grep sed gawk tar gzip xz zstd findutils shadow sysvinit sysvinit-scripts eudev kmod iproute2 dhcpcd wget curl ca-certificates openssl dbus elogind
pack_mod "002-gui" xorg-server xinit xf86-video-vesa xf86-video-fbdev xf86-input-libinput libinput mesa libdrm fontconfig freetype dejavu-fonts-ttf gtk+3 gdk-pixbuf2 cairo pango harfbuzz glib2

if [ "$DESKTOP" = "xfce" ]; then
  pack_mod "003-xfce" xfce4-session xfwm4 xfdesktop xfce4-panel xfce4-settings thunar xfce4-terminal libxfce4ui libxfce4util xfconf garcon exo tumbler
else
  pack_mod "003-lxqt" lxqt-session openbox pcmanfm-qt lxqt-panel lxqt-config qterminal liblxqt libqtxdg kwindowsystem
fi

# 3. Copy your repo's iso/ folder + branding & build the ISO
cp -rn iso/* iso_build/
xorriso -as mkisofs \
  -o "slacked-os-${DESKTOP}-x86_64.iso" \
  -isohybrid-mbr /usr/lib/ISOLINUX/isohdpfx.bin \
  -c boot/syslinux/boot.cat \
  -b boot/syslinux/isolinux.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  iso_build/

# 4. Boot the ISO live on your screen so you can take a screenshot
KVM=""
[ -w /dev/kvm ] && KVM="-enable-kvm -cpu host"
qemu-system-x86_64 $KVM -m 2048 -smp 2 -vga std -cdrom "slacked-os-${DESKTOP}-x86_64.iso" -boot d
