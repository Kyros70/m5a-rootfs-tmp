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
run pacman -Syu --noconfirm --needed sudo mesa networkmanager firefox mpv imv zathura zathura-pdf-mupdf ark mousepad gparted \
	nmap tcpdump openssh tmux python jq cmatrix htop git base-devel scdoc \
	clang lld make pkgconf wayland wayland-protocols wlr-protocols cairo pango libxkbcommon pam libpng libjpeg-turbo glib2 \
	sway swaylock waybar foot fish fuzzel polkit-gnome wlsunset brightnessctl playerctl wireplumber pipewire pipewire-pulse \
	grim slurp satty wl-clipboard yazi btop libnotify xorg-xwayland xdg-desktop-portal xdg-desktop-portal-wlr \
	xdg-desktop-portal-gtk ttf-jetbrains-mono-nerd noto-fonts adw-gtk-theme breeze-icons fastfetch cava pavucontrol zoxide eza neovim dolphin labwc wlr-randr

run git clone --depth 1 https://github.com/jjsullivan5196/wvkbd /tmp/wvkbd
run make -C /tmp/wvkbd PREFIX=/usr all install
rm -rf root/tmp/wvkbd

run userdel -r alarm
run useradd -m -G wheel,video,input,render m5a
echo 'm5a:1234' | run chpasswd
echo '%wheel ALL=(ALL) NOPASSWD: ALL' > root/etc/sudoers.d/wheel
h=root/home/m5a
rm -f $h/.bash_profile $h/.bashrc
run su - m5a -c 'git clone --depth 1 https://gitlab.com/rmuxnet/dotfiles ~/Projects/dotfiles && DOTFILES_SWAY_AUTOSTART=1 sh ~/Projects/dotfiles/install.sh'
echo '%wheel ALL=(ALL) ALL' > root/etc/sudoers.d/wheel

echo m5a > root/etc/hostname
echo 'PARTLABEL=linux / ext4 defaults,noatime,x-systemd.growfs 0 1' > root/etc/fstab
run systemctl enable NetworkManager serial-getty@ttyGS0.service
mkdir -p root/etc/systemd/system/getty@tty1.service.d
printf '[Service]\nExecStart=\nExecStart=-/usr/bin/agetty --autologin m5a --noclear %%I $TERM\n' > root/etc/systemd/system/getty@tty1.service.d/autologin.conf

mkdir -p $h/.config/labwc
echo labwc > $h/.config/wm
cat > $h/.config/labwc/environment <<'X'
XDG_CURRENT_DESKTOP=labwc:wlroots
XKB_DEFAULT_LAYOUT=us
QT_QPA_PLATFORMTHEME=gtk3
X
cat > $h/.config/labwc/autostart <<'X'
wlr-randr --output DSI-1 --transform 90 --scale 1.25
dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
berrybg -i ~/Pictures/Wallpapers/sway-dark-fog.jpg -m fill >/dev/null 2>&1 &
waybar >/dev/null 2>&1 &
berrynoti >/dev/null 2>&1 &
/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 >/dev/null 2>&1 &
wvkbd-mobile-intl --hidden -L 220 >/dev/null 2>&1 &
foot sh -c 'fastfetch; exec fish' >/dev/null 2>&1 &
X
cat > $h/.config/labwc/rc.xml <<'X'
<?xml version="1.0"?>
<labwc_config>
  <theme><cornerRadius>6</cornerRadius><font name="JetBrainsMono Nerd Font" size="12"/></theme>
  <touch mapToOutput="DSI-1" mouseEmulation="yes"/>
  <keyboard><default/></keyboard>
  <mouse><default/></mouse>
</labwc_config>
X
cat > $h/.config/labwc/themerc-override <<'X'
border.width: 2
window.button.width: 36
window.button.height: 32
window.active.border.color: #9cc79a
window.inactive.border.color: #2a3228
window.active.title.bg.color: #141813
window.inactive.title.bg.color: #141813
window.active.label.text.color: #e3e9df
window.inactive.label.text.color: #97a399
window.active.button.unpressed.image.color: #9cc79a
window.inactive.button.unpressed.image.color: #97a399
menu.items.bg.color: #141813
menu.items.text.color: #e3e9df
menu.items.active.bg.color: #2a3228
menu.items.active.text.color: #9cc79a
X
python3 - $h/.config/waybar/config.jsonc <<'X'
import json,sys
p=sys.argv[1]
c=json.load(open(p))
c['height']=40
c['modules-left']=['custom/apps','custom/term','custom/files','custom/web','custom/kbd','wlr/taskbar']
c['modules-right']=[m for m in c['modules-right'] if m!='temperature']+['custom/power']
c['wlr/taskbar']={'format':'{icon}','icon-size':24,'on-click':'activate','on-click-right':'close'}
for n,label,cmd in [('apps','APPS','fuzzel'),('term','TERM','foot'),('files','FILES','dolphin'),('web','WEB','firefox'),('kbd','KBD','pkill -SIGRTMIN -f wvkbd'),
	('power','OFF',"c=$(printf 'cancel\\nreboot\\npoweroff' | fuzzel --dmenu); [ \"$c\" = cancel ] || systemctl $c")]:
	c['custom/'+n]={'format':' %s '%label,'on-click':cmd,'tooltip':False}
json.dump(c,open(p,'w'),indent=2,ensure_ascii=False)
X
echo '#taskbar button { padding: 0 8px; } #taskbar button.active { border-bottom: 2px solid #9cc79a; }' >> $h/.config/waybar/style.css
run chown -R m5a:m5a /home/m5a
yes | run pacman -Scc
rm root/etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf root/etc/resolv.conf
umount -R root/dev root/proc root/sys root
truncate -s 9G rootfs.img
mkfs.ext4 -q -L linux -d root rootfs.img
xz -T0 -3 -c rootfs.img > labwc-rootfs.img.xz
