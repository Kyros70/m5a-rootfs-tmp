import glob,json,os,subprocess as sp,urllib.request as u

def get(url):
    return u.urlopen(u.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=120).read()

def install(root):
    for m in sorted(glob.glob(root+'/**/metadata.json',recursive=True),key=len):
        j=json.load(open(m))
        if j.get('KPackageStructure')=='Plasma/Applet' or 'X-Plasma-API-Minimum-Version' in j:
            i=j['KPlugin']['Id']
            sp.run(['kpackagetool6','-g','-t','Plasma/Applet','-i',os.path.dirname(m)],check=True)
            return i
    raise SystemExit('no applet in '+root)

def store(name,key):
    api='https://api.kde-look.org/ocs/v1/content/data'
    if key.isdigit():
        d=json.loads(get(f'{api}/{key}?format=json'))['data'][0]
    else:
        l=json.loads(get(f'{api}?format=json&search={key}'))['data']
        d=next(x for x in l if 'separator' in x['name'].lower())
    os.makedirs('/build/'+name)
    open('/build/f','wb').write(get(d['downloadlink1']))
    sp.run(['bsdtar','-xf','/build/f','-C','/build/'+name],check=True)
    return install('/build/'+name)

ids={n:install('/build/'+n) for n in ('kurve','plasmusic')}
ids['ginti']=store('ginti','2146553')
ids['sep']=store('sep','Latte+Separator')

w=json.loads(get('https://wallhaven.cc/api/v1/w/o5k7kl'))['data']['path']
os.makedirs('/usr/share/rice',exist_ok=True)
wall='/usr/share/rice/wallpaper'+os.path.splitext(w)[1]
open(wall,'wb').write(get(w))

clock='Inter'
try:
    open('/build/v.zip','wb').write(get('https://dl.dafont.com/dl/?f=verse_robo'))
    os.makedirs('/usr/share/fonts/verse',exist_ok=True)
    sp.run(['bsdtar','-xf','/build/v.zip','-C','/usr/share/fonts/verse'],check=True)
    sp.run(['fc-cache','-f'],check=True)
    clock=sp.check_output(['fc-scan','-f','%{family[0]}\n',glob.glob('/usr/share/fonts/verse/**/*.?tf',recursive=True)[0]],text=True).split('\n')[0]
except Exception as e:
    print('WARNING: Verse Robo not installed:',e)

js='''
panels().forEach(function(p){p.remove()});
function bar(align, list){
  var p = new Panel; p.location = "bottom"; p.height = 48; p.opacity = "adaptive"; p.floating = true;
  p.lengthMode = "fit"; p.alignment = align; p.hiding = "dodgewindows";
  list.forEach(function(i){p.addWidget(i)});
}
bar("left", ["org.kde.plasma.kickoff", "%(ginti)s", "%(plasmusic)s"]);
bar("center", ["org.kde.plasma.icontasks", "%(sep)s", "org.kde.plasma.notifications"]);
bar("right", ["org.kde.plasma.systemtray", "org.kde.plasma.userswitcher"]);
panels().forEach(function(p){p.widgets().forEach(function(w){
  if (w.type == "org.kde.plasma.icontasks") {
    w.currentConfigGroup = ["General"];
    w.writeConfig("launchers", ["applications:org.kde.dolphin.desktop","applications:systemsettings.desktop","applications:org.kde.konsole.desktop"]);
  }
})});
var d = desktops()[0]; var g = screenGeometry(0);
[[0, 2], [g.width - Math.round(g.width*0.14), 3]].forEach(function(e){
  var k = d.addWidget("%(kurve)s", e[0], Math.round(g.height*0.27), Math.round(g.width*0.14), Math.round(g.height*0.56));
  k.currentConfigGroup = ["General"];
  k.writeConfig("orientation", e[1]); k.writeConfig("desktopWidgetBg", 0);
});
var c = d.addWidget("org.kde.plasma.digitalclock", g.width - 340, 20, 320, 100);
c.currentConfigGroup = ["Appearance"];
c.writeConfig("showDate", false); c.writeConfig("autoFontAndSize", false);
c.writeConfig("fontFamily", "%(clock)s"); c.writeConfig("fontSize", 64);
var s = d.addWidget("org.kde.plasma.systemmonitor", 20, 20, 240, 130);
s.currentConfigGroup = ["Appearance"];
s.writeConfig("chartFace", "org.kde.ksysguard.textonly"); s.writeConfig("title", "");
s.currentConfigGroup = ["Sensors"];
s.writeConfig("highPrioritySensorIds", '["cpu/all/usage","cpu/all/averageTemperature","memory/physical/used","os/system/uptime"]');
''' % dict(ids,clock=clock)
open('/usr/share/rice/layout.js','w').write(js)

def conf(name,text):
    p='/etc/skel/.config/'+name
    os.makedirs(os.path.dirname(p),exist_ok=True)
    open(p,'w').write(text)

conf('kdeglobals','[General]\nfont=Inter,10\nmenuFont=Inter,10\ntoolBarFont=Inter,10\n[Icons]\nTheme=Reversal-green-dark\n[KDE]\nwidgetStyle=Darkly\n')
conf('kwinrc','[org.kde.kdecoration2]\nlibrary=org.kde.klassy\ntheme=Klassy\n[Wayland]\nInputMethod=/usr/share/applications/com.github.maliit.keyboard.desktop\n[Plugins]\nblurEnabled=false\ncontrastEnabled=true\nbetter_blur_dxEnabled=true\nkwin4_effect_shapecornersEnabled=true\n')
conf('klassy/klassyrc','[TitleBarOpacity]\nTitleBarOpacityActive=70\nTitleBarOpacityInactive=70\nOverrideTitleBarOpacityActive=true\nOverrideTitleBarOpacityInactive=true\n')
conf('darklyrc','[Style]\nMenuOpacity=70\nDolphinSidebarOpacity=70\nDolphinViewOpacity=70\nMenuBarOpacity=70\nToolBarOpacity=70\nTabBarOpacity=100\n')
conf('plasmarc','[Theme]\nname=sumac-night-molten-glass-plasma\n')
conf('autostart/rice.desktop','[Desktop Entry]\nType=Application\nName=rice\nExec=/usr/bin/rice-setup\n')
open('/usr/bin/rice-setup','w').write(f'''#!/bin/sh
sleep 10
o=$(kscreen-doctor -o | sed 's/\\x1b\\[[0-9;]*m//g' | awk '/^Output:/{{print $3; exit}}')
[ -e ~/.config/rice-rotated ] || {{ kscreen-doctor -o | grep -q '720x1612' && kscreen-doctor output.$o.rotation.left; touch ~/.config/rice-rotated; }}
sleep 3
plasma-apply-colorscheme BreezeDark
plasma-apply-wallpaperimage {wall}
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat /usr/share/rice/layout.js)" && rm ~/.config/autostart/rice.desktop
''')
os.chmod('/usr/bin/rice-setup',0o755)
