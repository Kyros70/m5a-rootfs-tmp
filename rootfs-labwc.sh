#!/bin/bash
# Arch Linux ARM + labwc image for the "linux" partition. Run as root on arm64.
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
run pacman -Syu --noconfirm --needed sudo mesa networkmanager bluez bluez-utils firefox mpv imv zathura zathura-pdf-mupdf ark mousepad gparted dolphin network-manager-applet blueman wdisplays nwg-look gnome-system-monitor gnome-calculator gnome-disk-utility \
	nmap tcpdump openssh tmux python jq cmatrix htop btop git neovim fastfetch \
	labwc waybar swaybg mako fuzzel alacritty foot zsh wlr-randr polkit-gnome brightnessctl playerctl wireplumber pipewire pipewire-pulse pavucontrol \
	grim slurp wl-clipboard libnotify xorg-xwayland xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk \
	ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols noto-fonts noto-fonts-emoji noto-fonts-cjk ttf-dejavu ttf-liberation otf-font-awesome inter-font adw-gtk-theme papirus-icon-theme librsvg \
	gcc make pkgconf scdoc wayland wayland-protocols cairo pango libxkbcommon

run git clone --depth 1 https://github.com/jjsullivan5196/wvkbd /tmp/wvkbd
run make -C /tmp/wvkbd PREFIX=/usr all install
rm -rf root/tmp/wvkbd

run pacman -Rns --noconfirm gcc make scdoc || true
run userdel -r alarm
run useradd -m -G wheel,video,input,render -s /usr/bin/zsh m5a
echo 'm5a:1234' | run chpasswd
echo '%wheel ALL=(ALL) ALL' > root/etc/sudoers.d/wheel
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' root/etc/locale.gen
run locale-gen
echo 'LANG=en_US.UTF-8' > root/etc/locale.conf
ln -sf /usr/share/zoneinfo/Europe/Amsterdam root/etc/localtime

echo m5a > root/etc/hostname
echo 'PARTLABEL=linux / ext4 defaults,noatime,x-systemd.growfs 0 1' > root/etc/fstab
run systemctl enable NetworkManager bluetooth serial-getty@ttyGS0.service
mkdir -p root/etc/systemd/system/getty@tty1.service.d root/etc/systemd/logind.conf.d root/usr/share/backgrounds root/usr/share/themes/M5A/openbox-3
printf '[Service]\nExecStart=\nExecStart=-/usr/bin/agetty --autologin m5a --noclear %%I $TERM\n' > root/etc/systemd/system/getty@tty1.service.d/autologin.conf
printf '[Login]\nHandlePowerKey=ignore\nHandlePowerKeyLongPress=poweroff\n' > root/etc/systemd/logind.conf.d/m5a.conf
cp labwc/bin/* root/usr/bin/
cp -a labwc/home/. root/home/m5a/
cp labwc/theme/*.svg root/usr/share/themes/M5A/openbox-3/
python3 labwc/wall.py > root/tmp/wall.svg
run rsvg-convert -o /usr/share/backgrounds/m5a.png /tmp/wall.svg
rm root/tmp/wall.svg
for f in /usr/share/icons/Papirus/64x64/apps/{distributor-logo-archlinux,system-file-manager,firefox,utilities-terminal,accessories-text-editor,mpv,preferences-system}.svg /usr/share/icons/Papirus/64x64/devices/input-keyboard.svg; do
	[ -e root$f ] || echo "missing icon $f"
done
run chown -R m5a:m5a /home/m5a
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
xz -T0 -6 -c rootfs.img > labwc-rootfs.img.xz
