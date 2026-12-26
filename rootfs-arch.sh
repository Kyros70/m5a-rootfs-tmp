#!/bin/bash
# Arch Linux ARM + bspwm image for the "linux" partition. Run as root on arm64.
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
run pacman -Syu --noconfirm --needed \
	sudo xorg-server xorg-xinit xorg-xrandr xorg-xsetroot xorg-xinput xorg-xrdb mesa \
	bspwm sxhkd polybar rofi picom alacritty dunst \
	firefox thunar thunar-volman gvfs mousepad ristretto mpv xarchiver zathura zathura-pdf-mupdf galculator \
	networkmanager network-manager-applet pipewire pipewire-pulse wireplumber pavucontrol lxappearance arandr brightnessctl gparted \
	btop htop fastfetch cmatrix neovim git nmap tcpdump openssh tmux python \
	ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji papirus-icon-theme arc-gtk-theme \
	base-devel libx11 libxtst libxft libxinerama
run git clone --depth 1 https://git.suckless.org/svkbd /tmp/svkbd
run make -C /tmp/svkbd LAYOUT=mobile-intl PREFIX=/usr install
rm -rf root/tmp/svkbd

run userdel -r alarm
run useradd -m -G wheel,video,input,render m5a
echo 'm5a:1234' | run chpasswd
echo '%wheel ALL=(ALL) ALL' > root/etc/sudoers.d/wheel
echo m5a > root/etc/hostname
echo 'PARTLABEL=linux / ext4 defaults,noatime,x-systemd.growfs 0 1' > root/etc/fstab
run systemctl enable NetworkManager serial-getty@ttyGS0.service
mkdir -p root/etc/systemd/system/getty@tty1.service.d
printf '[Service]\nExecStart=\nExecStart=-/usr/bin/agetty --autologin m5a --noclear %%I $TERM\n' > root/etc/systemd/system/getty@tty1.service.d/autologin.conf

cat > root/etc/X11/xorg.conf.d/10-m5a.conf <<'X'
Section "OutputClass"
	Identifier "sprd"
	MatchDriver "sprd"
	Driver "modesetting"
	Option "PrimaryGPU" "true"
EndSection
Section "Monitor"
	Identifier "DSI-1"
	Option "Rotate" "right"
EndSection
Section "InputClass"
	Identifier "touch"
	MatchIsTouchscreen "on"
	Option "TransformationMatrix" "0 1 0 -1 0 1 0 0 1"
EndSection
X

h=root/home/m5a
mkdir -p $h/.config/{bspwm,sxhkd,polybar,alacritty,rofi}
echo '[ -z "$DISPLAY" ] && [ "$(tty)" = /dev/tty1 ] && exec startx' > $h/.bash_profile
printf 'xrdb -merge ~/.Xresources\nexec bspwm\n' > $h/.xinitrc
echo 'Xft.dpi: 130' > $h/.Xresources
cat > $h/.config/bspwm/bspwmrc <<'X'
#!/bin/sh
bspc monitor -d term web files misc
bspc config border_width 2
bspc config window_gap 8
bspc config focused_border_color '#00ff66'
bspc config normal_border_color '#0f3d22'
xsetroot -solid '#030805' -cursor_name left_ptr
sxhkd &
picom --backend glx --vsync &
polybar m5a &
dunst &
nm-applet &
systemctl --user start pipewire pipewire-pulse wireplumber
alacritty -e sh -c 'fastfetch; exec bash' &
X
chmod +x $h/.config/bspwm/bspwmrc
cat > $h/.config/sxhkd/sxhkdrc <<'X'
super + Return
	alacritty
super + d
	rofi -show drun
super + q
	bspc node -c
super + {1-4}
	bspc desktop -f '^{1-4}'
X
cat > $h/.config/polybar/config.ini <<'X'
[bar/m5a]
width = 100%
height = 56
background = #cc030805
foreground = #00ff66
font-0 = "JetBrainsMono Nerd Font:size=13;4"
padding = 2
module-margin = 2
modules-left = menu term kb close
modules-center = ws
modules-right = cpu mem bat date power
enable-ipc = true

[module/menu]
type = custom/text
format = " APPS "
click-left = rofi -show drun
[module/term]
type = custom/text
format = " TERM "
click-left = alacritty
[module/kb]
type = custom/text
format = " KBD "
click-left = pkill svkbd || svkbd-mobile-intl -d -g 1612x260+0-0 &
[module/close]
type = custom/text
format = " X "
click-left = bspc node -c
[module/power]
type = custom/text
format = " OFF "
click-left = sh -c 'c=$(printf "cancel\nreboot\npoweroff" | rofi -dmenu); [ "$c" = cancel ] || systemctl $c'
[module/ws]
type = internal/bspwm
label-focused = [%name%]
label-focused-padding = 1
label-occupied-padding = 1
label-empty-padding = 1
label-empty-foreground = #2a6b45
[module/cpu]
type = internal/cpu
label = CPU %percentage%%
[module/mem]
type = internal/memory
label = RAM %percentage_used%%
[module/bat]
type = custom/script
exec = cat /sys/class/power_supply/*/capacity | head -n1
format-prefix = "BAT "
interval = 30
[module/date]
type = internal/date
date = %H:%M
label = %date%
X
cat > $h/.config/alacritty/alacritty.toml <<'X'
[window]
opacity = 0.85
padding = { x = 8, y = 8 }
[font]
size = 11
normal = { family = "JetBrainsMono Nerd Font" }
[colors.primary]
background = "#030805"
foreground = "#00ff66"
X
cat > $h/.config/rofi/config.rasi <<'X'
configuration { show-icons: true; icon-theme: "Papirus-Dark"; font: "JetBrainsMono Nerd Font 14"; }
* { background-color: #030805; text-color: #00ff66; }
window { width: 50%; border: 2px; border-color: #00ff66; }
element selected { background-color: #0f3d22; }
X
printf '[Settings]\ngtk-theme-name=Arc-Dark\ngtk-icon-theme-name=Papirus-Dark\n' > settings.ini
install -Dm644 settings.ini $h/.config/gtk-3.0/settings.ini
run chown -R m5a:m5a /home/m5a
yes | run pacman -Scc
rm root/etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf root/etc/resolv.conf
umount -R root/dev root/proc root/sys root
truncate -s 9G rootfs.img
mkfs.ext4 -q -L linux -d root rootfs.img
xz -T0 -3 -c rootfs.img > arch-rootfs.img.xz
