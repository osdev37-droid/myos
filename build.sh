#!/bin/bash
# Run on Debian 12 (amd64) as root: sudo ./build.sh
set -e
apt-get update
apt-get install -y live-build build-essential nasm libx11-dev libimlib2-dev x11-apps imagemagick sox
make
mkdir -p iso && cd iso
lb config --distribution bookworm --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --bootappend-live "boot=live components quiet splash"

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
plymouth
libimlib2
feh
L

cp ../myos-shell config/includes.chroot/usr/local/bin/
mkdir -p config/includes.chroot/usr/share/myos/textures
cp ../textures/*.png config/includes.chroot/usr/share/myos/textures/ 2>/dev/null || true
cat > config/includes.chroot/etc/xdg/openbox/autostart <<A
[ -f /usr/share/myos/textures/wallpaper.png ] && feh --bg-tile /usr/share/myos/textures/wallpaper.png &
(sleep 2; pw-play /usr/share/myos/startup.wav) &
nm-applet &
myos-shell &
A

# mouse cursor theme from textures/cursor.png (32x32, tip at top left)
C=config/includes.chroot/usr/share/icons/myos
mkdir -p $C/cursors
echo "32 1 1 ../textures/cursor.png" | xcursorgen - $C/cursors/left_ptr
ln -sf left_ptr $C/cursors/default
ln -sf left_ptr $C/cursors/arrow
printf '[Icon Theme]\nName=myos\nInherits=Adwaita\n' > $C/index.theme
echo 'export XCURSOR_THEME=myos' > config/includes.chroot/etc/xdg/openbox/environment

# startup: boot screen (logo + loading dots) and chime, all generated here
P=config/includes.chroot/usr/share/plymouth/themes/myos
mkdir -p $P config/includes.chroot/usr/share/myos
# one red dot; the script arranges copies into a swirl
convert -size 64x64 xc:none -fill '#d70a53' -draw 'circle 32,32 32,2' PNG32:$P/dot.png

cat > $P/myos.plymouth <<T
[Plymouth Theme]
Name=MyOS
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/myos
ScriptFile=/usr/share/plymouth/themes/myos/myos.script
T

cat > $P/myos.script <<'T'
Window.SetBackgroundTopColor(0.10, 0.10, 0.12);
Window.SetBackgroundBottomColor(0.02, 0.02, 0.03);
cx = Window.GetWidth() / 2;
cy = Window.GetHeight() / 2;
dot = Image("dot.png");
N = 36;
for (i = 0; i < N; i++) {
    size = Math.Int(6 + i * 0.5);
    a = i * 0.29;
    r = 22 + i * 2.2;
    d[i] = Sprite(dot.Scale(size, size));
    d[i].SetPosition(cx + Math.Cos(a) * r - size / 2, cy + Math.Sin(a) * r - size / 2, 1);
}
tick = 0;
fun refresh() {
    tick++;
    head = Math.Int(tick * 0.8) % N;
    for (i = 0; i < N; i++) {
        behind = (head - i + N) % N;
        d[i].SetOpacity(1 - behind * 0.8 / N);
    }
}
Plymouth.SetRefreshFunction(refresh);
T

# chime: three rising notes
W=config/includes.chroot/usr/share/myos
sox -n n1.wav synth 0.18 triangle 523.25 fade 0.01 0.18 0.08
sox -n n2.wav synth 0.18 triangle 659.25 fade 0.01 0.18 0.08
sox -n n3.wav synth 0.70 triangle 783.99 fade 0.01 0.70 0.55
sox n1.wav n2.wav n3.wav $W/startup.wav vol 0.6

cat > config/hooks/normal/0600-bootscreen.hook.chroot <<'H'
#!/bin/sh
set -e
plymouth-set-default-theme -R myos
H
chmod +x config/hooks/normal/0600-bootscreen.hook.chroot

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
