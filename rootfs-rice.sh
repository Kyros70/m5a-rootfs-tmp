#!/bin/bash
# Arch Linux ARM + KDE Plasma rice image for the "linux" partition. Run as root on arm64.
set -e
curl -fL -o alarm.tar.gz http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz
curl -fL -o alarm.sig http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz.sig
export GNUPGHOME=$(mktemp -d)
gpg --keyserver keyserver.ubuntu.com --recv-keys 68B3537F39A313B3E574D06777193F152BDBE6A6
gpg --verify alarm.sig alarm.tar.gz
mkdir root
bsdtar -xpf alarm.tar.gz -C root
mount --bind root root
for d in dev proc sys; do mount --rbind /$d root/$d; mount --make-rslave root/$d; done
rm root/etc/resolv.conf
cp -L /etc/resolv.conf root/etc/resolv.conf
sed -i 's/^CheckSpace/#CheckSpace/; s/^\[options\]/[options]\nDisableSandbox/' root/etc/pacman.conf
run() { chroot root "$@"; }
run pacman-key --init
run pacman-key --populate archlinuxarm
run pacman -Rns --noconfirm linux-aarch64
run sh -c 'pacman -Qq | grep ^linux-firmware | xargs -r pacman -Rdd --noconfirm'
run pacman -Syu --noconfirm --needed sudo mesa networkmanager bluez bluez-utils pipewire pipewire-pulse wireplumber \
	plasma-desktop plasma-workspace kwin sddm systemsettings konsole dolphin kscreen powerdevil plasma-nm plasma-pa bluedevil breeze breeze-gtk kde-gtk-config \
	plasma-systemmonitor ksystemstats maliit-keyboard fish fastfetch cava python-websockets qt6-websockets qt6-5compat qt6-multimedia qt6-tools playerctl \
	inter-font noto-fonts noto-fonts-emoji noto-fonts-cjk ttf-dejavu ttf-nerd-fonts-symbols gtk-update-icon-cache \
	gnome-disk-utility filelight flatpak kcalc kwrite kmenuedit qbittorrent easyeffects filezilla gimp virt-manager lutris \
	base-devel git cmake extra-cmake-modules

mkdir -p root/build
cp rice/setup.py root/build/
build() {
	run git clone --depth 1 "https://github.com/$1" "/build/$2"
	run cmake -S "/build/$2" -B "/build/$2/out" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DBUILD_QT5=OFF -DBUILD_QT6=ON
	run cmake --build "/build/$2/out" -j"$(nproc)"
	run cmake --install "/build/$2/out"
}
build paulmcauley/klassy klassy
build Bali10050/Darkly darkly
build matinlotfali/KDE-Rounded-Corners corners
build xarblu/kwin-effects-better-blur-dx blur
for r in yeyushengfan258/Reversal-icon-theme:icons doncsugar/sumac-theme:sumac luisbocanegra/plasma-audio-visualizer:kurve ccatterina/plasmusic-toolbar:plasmusic EliverLara/AndromedaLauncher:andromeda; do
	run git clone --depth 1 "https://github.com/${r%:*}" "/build/${r#*:}"
done
run bash -c 'cd /build/icons && ./install.sh -d /usr/share/icons -t green'
mkdir -p root/usr/share/plasma/desktoptheme root/etc/sddm.conf.d
cp -r root/build/sumac/plasma-styles/sumac-night-plasma root/usr/share/plasma/desktoptheme/
run python3 /build/setup.py
curl -fL -o zen.tar.xz https://github.com/zen-browser/desktop/releases/latest/download/zen.linux-aarch64.tar.xz
bsdtar -xf zen.tar.xz -C root/opt
rm zen.tar.xz
ln -s /opt/zen/zen root/usr/bin/zen-browser
printf '[Desktop Entry]\nType=Application\nName=Zen Browser\nExec=zen-browser %%u\nIcon=zen-browser\nCategories=Network;WebBrowser;\nMimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;\n' > root/usr/share/applications/zen.desktop
printf '[Autologin]\nUser=m5a\nSession=plasma\n' > root/etc/sddm.conf.d/autologin.conf
rm -rf root/build
run pacman -Rns --noconfirm cmake extra-cmake-modules || true

run userdel -r alarm
run useradd -m -G wheel,video,input,render -s /usr/bin/fish m5a
echo 'm5a:1234' | run chpasswd
echo '%wheel ALL=(ALL) ALL' > root/etc/sudoers.d/wheel
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' root/etc/locale.gen
run locale-gen
echo 'LANG=en_US.UTF-8' > root/etc/locale.conf
ln -sf /usr/share/zoneinfo/Europe/Amsterdam root/etc/localtime

echo m5a > root/etc/hostname
echo 'PARTLABEL=linux / ext4 defaults,noatime,x-systemd.growfs 0 1' > root/etc/fstab
run systemctl enable NetworkManager bluetooth sddm serial-getty@ttyGS0.service
mkdir -p root/etc/systemd/logind.conf.d
printf '[Login]\nHandlePowerKey=ignore\n' > root/etc/systemd/logind.conf.d/m5a.conf
yes | run pacman -Scc
rm root/etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf root/etc/resolv.conf
run gpgconf --homedir /etc/pacman.d/gnupg --kill all || true
umount -R -l root/dev root/proc root/sys root
truncate -s 8G rootfs.img
mkdir clean
mount --bind root clean
mkfs.ext4 -q -L linux -d clean rootfs.img
umount clean
xz -T0 -6 -c rootfs.img > rice-rootfs.img.xz
