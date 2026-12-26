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
	xdg-desktop-portal-gtk ttf-jetbrains-mono-nerd noto-fonts adw-gtk-theme breeze-icons fastfetch cava pavucontrol zoxide eza neovim dolphin labwc wlr-randr librsvg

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
berrybg -i ~/Pictures/Wallpapers/m5a.png -m fill >/dev/null 2>&1 &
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
python3 - $h <<'X'
import json,sys,random,os
h=sys.argv[1]
def btn(icon,cmd): return {'format':icon,'on-click':cmd,'tooltip':False}
top={'layer':'top','position':'top','height':32,
 'modules-left':['custom/logo','wlr/taskbar#title'],
 'modules-right':['network','pulseaudio','battery','clock','custom/power'],
 'custom/logo':btn('\uf303','fuzzel'),
 'wlr/taskbar#title':{'format':'{title:.30}','active-first':True,'on-click':'activate'},
 'network':{'format-wifi':'\uf1eb','format-ethernet':'\uf0e8','format-disconnected':'\uf1eb off'},
 'pulseaudio':{'format':'\uf028 {volume}%','on-click':'pavucontrol'},
 'battery':{'format':'\uf240 {capacity}%'},
 'clock':{'format':'{:%a, %b %d  %H:%M}'},
 'custom/power':btn('\uf011',"c=$(printf 'cancel\\nreboot\\npoweroff' | fuzzel --dmenu); [ \"$c\" = cancel ] || systemctl $c")}
apps=[('apps','\uf00a','fuzzel'),('term','\uf120','foot'),('files','\uf07b','dolphin'),('web','\uf269','firefox'),('kbd','\uf11c','pkill -SIGRTMIN -f wvkbd')]
dock={'layer':'top','position':'bottom','name':'dock','height':54,'margin-bottom':6,'width':520,
 'modules-center':['custom/'+a[0] for a in apps]+['wlr/taskbar'],
 'wlr/taskbar':{'format':'{icon}','icon-size':30,'on-click':'activate','on-click-right':'close'}}
for n,i,c in apps: dock['custom/'+n]=btn(i,c)
json.dump([top,dock],open(h+'/.config/waybar/config.jsonc','w'),indent=2)
open(h+'/.config/waybar/style.css','w').write("""* { font-family: "JetBrainsMono Nerd Font", "Noto Sans"; font-size: 14px; border: none; min-height: 0; color: #e6e6f0; }
window#waybar { background: rgba(20,14,60,0.55); }
window#waybar.dock { background: rgba(28,24,56,0.72); border-radius: 18px; border: 1px solid rgba(255,255,255,0.12); }
#custom-logo, #custom-power, #network, #pulseaudio, #battery, #clock { padding: 0 10px; }
#title button { background: transparent; }
.dock .module button, .dock label.module { font-size: 24px; padding: 0 14px; border-radius: 12px; background: transparent; }
.dock #taskbar button.active { background: rgba(255,255,255,0.14); }
""")
random.seed(5)
W,H=1612,720
cols=['#3a16b8','#321298','#4a1680','#391070','#2a0a58','#1d0742','#12042c']
svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><rect width="100%%" height="100%%" fill="#2a10c0"/>'%(W,H)
for i,c in enumerate(cols):
    y=80+i*90; d='M0 %d'%y; x=0; cy=y
    while x<W:
        nx=x+400; ny=y+i*10+random.randint(-70,110)
        d+=' C %d %d %d %d %d %d'%(x+150,cy,nx-150,ny,nx,ny); x=nx; cy=ny
    svg+='<path d="%s L %d %d L 0 %d Z" fill="%s"/>'%(d,x,H,H,c)
open('wall.svg','w').write(svg+'</svg>')
os.makedirs(h+'/Pictures/Wallpapers',exist_ok=True)
X
cp wall.svg root/tmp/
run rsvg-convert -o /home/m5a/Pictures/Wallpapers/m5a.png /tmp/wall.svg
grep -rlE '141813|9cc79a|2a3228' $h/.config/foot $h/.config/fuzzel $h/.config/labwc | xargs sed -i 's/141813/22232e/g; s/9cc79a/8ab4f8/g; s/2a3228/3a3c4e/g'
run chown -R m5a:m5a /home/m5a
yes | run pacman -Scc
rm root/etc/resolv.conf
ln -s ../run/systemd/resolve/stub-resolv.conf root/etc/resolv.conf
run gpgconf --homedir /etc/pacman.d/gnupg --kill all || true
umount -R -l root/dev root/proc root/sys root
truncate -s 9G rootfs.img
mkfs.ext4 -q -L linux -d root rootfs.img
xz -T0 -3 -c rootfs.img > labwc-rootfs.img.xz
