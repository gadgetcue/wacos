exec(open('gen.py').read())
# ---------- Control center + notifications ----------
def tile(i,t,s,on=True):
    bg='var(--acc)' if on else 'var(--fill)'; col='var(--on)' if on else 'var(--tx)'
    return f'<div class="card" style="display:flex;align-items:center;gap:10px;padding:12px"><span style="width:36px;height:36px;border-radius:50%;display:grid;place-items:center;background:{bg};color:{col}">{g(i)}</span><div><div class="b">{t}</div><div class="mut" style="font-size:12px">{s}</div></div></div>'
def slider(i,t,p):
    return f'<div class="card" style="padding:12px 14px"><div class="b" style="margin-bottom:8px">{t}</div><div style="display:flex;align-items:center;gap:10px">{g(i)}<div class="bar" style="flex:1;height:8px"><i style="width:{p}%"></i></div></div></div>'
def note(i,c,app,t,b,time):
    return f'<div class="glass" style="border-radius:22px;padding:14px 16px;display:flex;gap:12px">{ic(i,c,"s")}<div style="flex:1"><div style="display:flex"><span class="b">{app}</span><span class="sp"></span><span class="mut" style="font-size:12px">{time}</span></div><div class="b" style="margin-top:2px">{t}</div><div class="mut">{b}</div></div></div>'
cc=f'''<div class="glass" style="position:absolute;right:14px;top:38px;width:340px;border-radius:26px;padding:14px;display:flex;flex-direction:column;gap:10px">
<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px">{tile('wifi','Wi-Fi','Home')}{tile('bt','Bluetooth','On')}{tile('moon','Focus','Off',False)}{tile('sun','Dark mode','Off',False)}</div>
{slider('sun','Display',70)}{slider('vol','Sound',45)}
<div class="card" style="padding:12px 14px"><div class="b" style="margin-bottom:6px">App layers</div>
<div class="row" style="padding:5px 0">{g('win')}<span>Windows</span><span class="sp"></span><span class="mut" style="font-size:12px">Running</span><span class="sw on"></span></div>
<div class="row" style="padding:5px 0">{g('android')}<span>Android</span><span class="sp"></span><span class="mut" style="font-size:12px">Asleep</span><span class="sw on"></span></div>
<div class="row" style="padding:5px 0">{g('mac')}<span>Mac</span><span class="sp"></span><span class="mut" style="font-size:12px">Off</span><span class="sw"></span></div></div>
<div class="card" style="display:flex;align-items:center;gap:12px;padding:12px">{ic('music','c5')}<div style="flex:1"><div class="b">Nothing playing</div><div class="mut" style="font-size:12px">Music</div></div>{g('fwd')}</div></div>'''
notes_=f'''<div style="position:absolute;right:370px;top:38px;width:340px;display:flex;flex-direction:column;gap:10px">
{note('store','c1','App Store','Photo Editor is ready','The Windows app finished installing.','now')}
{note('mail','c2','Chat','New message','Android app notifications show up here too.','2m ago')}
{note('pulse','c2','System Monitor','Android layer went to sleep','Freed memory after 10 minutes without use.','14m ago')}
{note('cal','c4','Calendar','Team call at 6:30 PM','In 48 minutes','15m ago')}</div>'''
page('ControlCenter.dc.html','Control center and notifications',os_(mbar('Files')+files_win(60,100,620,600).replace('repeat(6,','repeat(3,')+notes_+cc+dock(('Files','Browser'))))

# ---------- Settings ----------
SETG=[[('wifi','Wi-Fi','c1'),('bt','Bluetooth','c1'),('web','Network','c1'),('batt','Battery','c2')],[('settings','General','c9'),('user','Accessibility','c1'),('sun','Appearance','c6'),('cc','Control Center','c9'),('display','Desktop & Dock','c6'),('sun','Displays','c1'),('photos','Wallpaper','c7')],[('bell','Notifications','c4'),('vol','Sound','c4'),('moon','Focus','c5')],[('lock','Lock Screen','c6'),('shield','Privacy & Security','c1'),('user','Users & Groups','c9')],[('linux','App Compatibility','c3')]]
def settings(sel,pane):
    side=TL+f'<div class="pill mut" style="justify-content:flex-start;margin-bottom:6px">{g("search")}Search</div>'+''.join('<div style="margin-bottom:8px">'+''.join(f'<div class="row{" on" if t==sel else ""}" style="padding:4px 8px"><span class="ic {c} si">{g(i)}</span><span>{t}</span></div>' for i,t,c in grp)+'</div>' for grp in SETG)
    return os_(mbar('System Settings','File Edit View Window Help')+f'<div class="win" style="left:200px;top:70px;width:1040px;height:700px"><div class="side" style="width:240px">{side}</div><div class="main" style="padding:26px 34px;gap:18px"><h1 style="font-size:24px">{sel}</h1>{pane}</div></div>'+dock(('Settings',)))
def srow(t,d,ctl):
    return f'<div style="display:flex;align-items:center;gap:16px;padding:12px 0;border-top:1px solid var(--line)"><div style="flex:1"><div class="b">{t}</div><div class="mut" style="font-size:12px">{d}</div></div>{ctl}</div>'
def mode(t,bg,fg,on=False):
    ring='box-shadow:0 0 0 3px var(--acc);' if on else ''
    return f'<div style="text-align:center"><div style="width:170px;height:106px;border-radius:14px;{ring}background:linear-gradient(180deg,#1f4f7e,#e59a7c);padding:14px"><div style="height:100%;border-radius:8px;background:{bg};padding:8px"><div style="width:50%;height:8px;border-radius:9px;background:{fg}"></div></div></div><div style="margin-top:8px;font-weight:{600 if on else 400}">{t}</div></div>'
sw=''.join(f'<span style="width:26px;height:26px;border-radius:50%;background:{c};{"box-shadow:0 0 0 2px var(--solid),0 0 0 4px "+c if k==0 else ""}"></span>' for k,c in enumerate(['#0060df','#7a3fe0','#d6336c','#d9480f','#b88400','#1f9d4d','#6b7280']))
appear=f'''<div class="card"><div class="b" style="margin-bottom:12px">Mode</div><div style="display:flex;gap:22px">{mode('Light','#fff','#d5d8e0',True)}{mode('Dark','#1d1e23','#4a4d59')}{mode('Auto','linear-gradient(90deg,#fff 50%,#1d1e23 50%)','#9aa0ad')}</div></div>
<div class="card" style="padding:4px 16px"><div style="display:flex;align-items:center;padding:12px 0"><div class="b" style="flex:1">Accent color</div><div style="display:flex;gap:12px">{sw}</div></div>
{srow('Glass transparency','How much of the wallpaper shows through panels, the Dock and menus.','<div class="bar" style="width:200px;height:8px"><i style="width:65%"></i></div>')}
{srow('Reduce transparency','Uses solid panels. Saves memory and graphics power on older hardware.','<span class="sw"></span>')}
{srow('Reduce motion','Replaces slide and zoom effects with a simple fade.','<span class="sw"></span>')}
{srow('Sidebar icon size','','<span class="pill">Medium</span>')}</div>'''
page('Settings.dc.html','Settings, Appearance',settings('Appearance',appear))
def comp(i,c,t,d,st,on,extra=''):
    return f'<div style="display:flex;align-items:center;gap:14px;padding:14px 0;border-top:1px solid var(--line)">{ic(i,c)}<div style="flex:1"><div class="b" style="font-size:15px">{t} {extra}</div><div class="mut">{d}</div></div><span class="mut">{st}</span><span class="sw{" on" if on else ""}"></span></div>'
compat=f'''<p class="mut" style="font-size:14px">Each layer starts when you open an app that needs it and goes to sleep when you close the last one.</p>
<div class="card" style="padding:2px 16px">
{comp('linux','c3','Linux apps','Built in, always available.','Always on',True).replace('border-top:1px solid var(--line)','')}
{comp('win','c1','Windows apps and games','Opens .exe and .msi files. Kernel anti-cheat games are not supported.','Running, 310 MB',True)}
{comp('android','c2','Android apps','Opens .apk files in their own windows.','Asleep',True)}
{comp('mac','c5','Mac apps','Simple apps and command-line tools only.','Off',False,'<span class="tag t-warn">Experimental</span>')}</div>
<div class="card" style="padding:4px 16px">{srow('Put idle layers to sleep after','Frees their memory when no app is using them.','<span class="pill">10 minutes</span>').replace('border-top:1px solid var(--line)','')}
{srow('Show a platform label on app windows','A small tag in the title bar tells you where an app comes from.','<span class="sw on"></span>')}
{srow('Open Windows games in game mode','Gives the game the full screen and pauses background work.','<span class="sw on"></span>')}</div>'''
page('SettingsCompat.dc.html','Settings, App Compatibility',settings('App Compatibility',compat))

# ---------- Monitor ----------
def stat(t,v,s,p):
    return f'<div class="card" style="flex:1"><div class="mut b" style="font-size:12px">{t}</div><div style="font-size:28px;font-weight:600;margin:4px 0 2px">{v}</div><div class="mut" style="font-size:12px;margin-bottom:10px">{s}</div><div class="bar"><i style="width:{p}%"></i></div></div>'
PR=[('Browser','lin','412 MB','3.1%'),('Windows layer','win','310 MB','1.4%'),('Photo Editor','win','268 MB','2.0%'),('Desktop and Dock','','96 MB','0.6%'),('Files','lin','54 MB','0.1%'),('Window manager','','48 MB','0.9%'),('Android layer','and','0 MB (asleep)','0.0%')]
W=['46%','18%','22%','14%']
rows=''
for k,(n,kk,m,cpu) in enumerate(PR):
    ws=[f' style="width:{x}"' for x in W] if False else ['']*4
    rows+=f'<tr><th scope="row" style="font-weight:500">{n}</th><td>{tag(kk) if kk else "System"}</td><td>{m}</td><td>{cpu}</td></tr>'
table=f'<table class="t"><thead><tr><th scope="col" style="width:46%">Name</th><th scope="col" style="width:18%">Kind</th><th scope="col" style="width:22%">Memory</th><th scope="col" style="width:14%">CPU</th></tr></thead><tbody>{rows}</tbody></table>'
mon=f'''<div class="win" style="left:210px;top:84px;width:1020px;height:560px"><div class="main" style="padding:14px 26px 20px;gap:16px">
<div style="display:flex;align-items:center;gap:12px">{TL.replace('padding:4px','')}<span class="b" style="font-size:15px">System Monitor</span><span class="sp"></span><span class="pill pri">Memory</span><span class="pill">CPU</span><span class="pill">Disk</span><span class="pill">Network</span></div>
<div style="display:flex;gap:14px">{stat('MEMORY USED','1.2 GB','of 8 GB',15)}{stat('CPU','8%','4 cores',8)}{stat('DISK','92 GB','of 240 GB',38)}{stat('SLEEPING LAYERS','2','Android, Mac',100)}</div>
{table}<div class="mut" style="font-size:12px">Sample figures for illustration. Real numbers depend on your hardware and apps.</div></div></div>'''
page('Monitor.dc.html','System monitor',os_(mbar('System Monitor','File Edit View Window Help')+mon+dock(('Files',))))

# ---------- Store ----------
def app(i,c,n,d,k,warn=''):
    return f'<div class="card" style="display:flex;gap:12px;align-items:center">{ic(i,c)}<div style="flex:1;min-width:0"><div class="b">{n}</div><div class="mut" style="font-size:12px">{d}</div><div style="margin-top:6px;display:flex;gap:6px;flex-wrap:wrap">{tag(k)}{warn}</div></div><button class="pill pri">Get</button></div>'
sside=TL+f'<div class="pill mut" style="justify-content:flex-start;margin-bottom:8px">{g("search")}Search</div>'+row('store','Discover',True)+row('grid','Apps')+row('games','Games')+'<div class="lab">Platforms</div>'+row('win','Windows')+row('android','Android')+row('mac','Mac')+row('linux','Linux')+'<div class="lab">Library</div>'+row('down','Updates',False,'<span class="tag t-win">3</span>')+row('check','Installed')
apps=app('photos','c1','Photo Editor','Edit and retouch pictures','win')+app('mail','c2','Chat','Messages and calls','and')+app('linux','c3','Code Studio','Write and run code','lin')+app('mac','c5','Sketch Pad','Drawing and notes','mac','<span class="tag t-warn">Experimental</span>')+app('grid','c3','Office Suite','Documents and sheets','win')+app('games','c4','Space Racer','Arcade racing game','win')+app('music','c4','Podcasts','Listen and subscribe','and')+app('games','c6','Arena Shooter','Online multiplayer','win','<span class="tag t-warn">Anti-cheat not supported</span>')+app('doc','c7','Text Editor','Fast plain-text editing','lin')
store=f'''<div class="win" style="left:130px;top:70px;width:1180px;height:650px"><div class="side">{sside}</div><div class="main" style="padding:22px 28px;gap:16px">
<div style="border-radius:24px;padding:26px 30px;color:#fff;background:linear-gradient(120deg,#12306b,#0060df)"><div style="font-size:12px;font-weight:600;opacity:.9">ONE STORE</div><h1 style="font-size:28px;margin:4px 0 6px">Apps and games from four platforms</h1><p style="font-size:14px;max-width:520px">Every app shows which platform it comes from. Install is one click, and WacOS picks the right layer for you.</p></div>
<div style="display:flex;gap:8px"><span class="pill pri">All</span><span class="pill">Windows</span><span class="pill">Android</span><span class="pill">Mac</span><span class="pill">Linux</span><span class="sp"></span><span class="pill">Sort: Popular</span></div>
<div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px">{apps}</div>
<div class="mut" style="font-size:12px">App names here are placeholders.</div></div></div>'''
page('Store.dc.html','App store',os_(mbar('App Store','File Edit Store Window Help')+store+dock(('App Store',))))

# ---------- Mixed ----------
def awin(x,y,w,h,t,k,inner,z=1):
    return f'<div class="win" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;flex-direction:column;z-index:{z}"><div style="display:flex;align-items:center;gap:10px;padding:10px 14px;border-bottom:1px solid var(--line)">{TL.replace("padding:4px 6px 12px","")}<span class="b">{t}</span><span class="sp"></span>{tag(k)}</div>{inner}</div>'
pe=f'<div style="flex:1;display:flex"><div style="width:52px;background:var(--card);display:flex;flex-direction:column;align-items:center;gap:16px;padding-top:16px">{g("search")}{g("sun")}{g("grid")}{g("photos")}</div><div style="flex:1;margin:16px;border-radius:12px;background:linear-gradient(160deg,#1f4f7e,#e59a7c)"></div><div style="width:170px;padding:14px;display:flex;flex-direction:column;gap:12px"><div class="b">Adjust</div><div>Brightness<div class="bar" style="margin-top:6px"><i style="width:60%"></i></div></div><div>Contrast<div class="bar" style="margin-top:6px"><i style="width:40%"></i></div></div><div>Warmth<div class="bar" style="margin-top:6px"><i style="width:72%"></i></div></div></div></div>'
chat='<div style="flex:1;padding:14px;display:flex;flex-direction:column;gap:10px"><div style="align-self:flex-start;background:var(--card);border-radius:18px;padding:8px 12px;max-width:80%">Did the Android app open?</div><div style="align-self:flex-end;background:var(--acc);color:var(--on);border-radius:18px;padding:8px 12px;max-width:80%">Yes, in its own window, next to everything else.</div><span class="sp"></span><div class="pill mut" style="justify-content:flex-start;height:38px">Message</div></div>'
term='<div style="flex:1;background:#15171c;color:#e6e8ee;padding:14px 16px;font:13px ui-monospace,Menlo,monospace;line-height:1.6">user@wacos ~ % layers status<br>linux&nbsp;&nbsp;&nbsp;&nbsp;always on<br>windows&nbsp;&nbsp;running&nbsp;&nbsp;1 app<br>android&nbsp;&nbsp;running&nbsp;&nbsp;1 app<br>mac&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;running&nbsp;&nbsp;1 app<br>user@wacos ~ % <span style="background:#e6e8ee">&nbsp;</span></div>'
sk=f'<div style="flex:1;position:relative;background:var(--card)"><svg viewBox="0 0 400 220" aria-hidden="true" style="position:absolute;inset:0;width:100%;height:100%"><path d="M40 160C90 40 150 200 210 90s110-30 150 60" fill="none" stroke="#5b33c9" stroke-width="5" stroke-linecap="round"></path><circle cx="300" cy="70" r="26" fill="none" stroke="#d9480f" stroke-width="5"></circle></svg></div>'
page('Mixed.dc.html','Apps from four platforms',os_(mbar('Photo Editor','File Edit Image Layer Window Help')+awin(60,60,720,440,'Photo Editor',"win",pe,1)+awin(1100,70,290,500,'Chat','and',chat,2)+awin(420,440,500,330,'Sketch Pad','mac',sk,3)+awin(950,595,440,200,'Terminal','lin',term,2)+dock(('Files','Terminal'))))

# ---------- Installer ----------
dlg=f'''<div style="position:absolute;inset:0;background:rgba(10,14,30,.25)"></div><div class="glass" style="position:absolute;left:470px;top:230px;width:500px;border-radius:28px;padding:30px;background:var(--solid);text-align:center">
<div style="display:flex;justify-content:center">{ic('win','c1','l')}</div><h1 style="font-size:20px;margin-top:16px">Install "Photo Editor"?</h1>
<p class="mut" style="font-size:14px;margin-top:8px">setup.exe is a Windows app. WacOS will install it with the Windows layer and add it to your apps like any other.</p>
<div class="card" style="text-align:left;margin-top:18px;display:flex;flex-direction:column;gap:8px"><div style="display:flex;gap:8px;align-items:center">{g('check')}Runs in its own sandbox, away from your files</div><div style="display:flex;gap:8px;align-items:center">{g('check')}Uses memory only while it is open</div><div style="display:flex;gap:8px;align-items:center">{g('shield')}Publisher could not be checked</div></div>
<div style="display:flex;gap:12px;margin-top:22px"><button class="pill big" style="flex:1">Cancel</button><button class="pill big pri" style="flex:1">Install</button></div></div>'''
page('Installer.dc.html','Opening a Windows installer',os_(mbar('Files')+files_win()+dlg+dock(('Files',))))
