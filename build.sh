#!/bin/bash
# Run on Debian 12 (amd64) as root: sudo ./build.sh
set -e
apt-get update
apt-get install -y live-build build-essential nasm libx11-dev libimlib2-dev
make
mkdir -p iso && cd iso
lb config --distribution bookworm --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware"

mkdir -p config/package-lists config/hooks/normal \
  config/includes.chroot/usr/local/bin config/includes.chroot/etc/xdg/openbox

cat > config/package-lists/myos.list.chroot <<L
xorg
openbox
lightdm
xterm
pcmanfm
curl
gpg
ca-certificates
network-manager
network-manager-gnome
firmware-linux
firmware-iwlwifi
firmware-realtek
pipewire-audio
libimlib2
feh
L

cp ../myos-shell config/includes.chroot/usr/local/bin/
mkdir -p config/includes.chroot/usr/share/myos/textures
cp ../textures/*.png config/includes.chroot/usr/share/myos/textures/ 2>/dev/null || true
cat > config/includes.chroot/etc/xdg/openbox/autostart <<A
[ -f /usr/share/myos/textures/wallpaper.png ] && feh --bg-tile /usr/share/myos/textures/wallpaper.png &
nm-applet &
myos-shell &
A

cat > config/hooks/normal/0500-edge-wine.hook.chroot <<'H'
#!/bin/sh
set -e
curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > /usr/share/keyrings/microsoft.gpg
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/edge stable main" > /etc/apt/sources.list.d/microsoft-edge.list
dpkg --add-architecture i386
apt-get update
apt-get install -y microsoft-edge-stable wine wine64 wine32:i386
H
chmod +x config/hooks/normal/0500-edge-wine.hook.chroot
lb build
echo "Done: iso/live-image-amd64.hybrid.iso"
