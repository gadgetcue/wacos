import json,os
R='/home/user/wacos/project/'
I=json.load(open('/home/user/wacos/icons.json'))
HEAD=open('/home/user/wacos/head.txt').read()
def g(n,st=''):
    s=f' style="{st}"' if st else ''
    return f'<svg class="g" viewBox="0 0 24 24" aria-hidden="true"{s}><path d="{I[n]}"></path></svg>'
def ic(n,c,size='',extra=''):
    return f'<span class="ic {c} {size} {extra}">{g(n)}</span>'
def page(fn,title,body,w=1440,h=900):
    tail=f'''</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''
    open(R+fn,'w').write(HEAD%title+body+'\n'+tail)
def mbar(app,menus='File Edit View Go Window Help'):
    m=''.join(f'<span>{x}</span>' for x in menus.split())
    return f'<div class="mbar">{g("logo")}<b>{app}</b>{m}<span class="sp"></span>{g("search")}{g("wifi")}{g("batt")}{g("cc")}<span>Fri 25 Dec</span><span>5:42 PM</span></div>'
DOCK=[('files','c1','Files'),('web','c7','Browser'),('mail','c3','Mail'),('cal','c4','Calendar'),('notes','c8','Notes'),('photos','c2','Photos'),('music','c5','Music'),('store','c1','App Store'),('term','c6','Terminal'),('settings','c9','Settings')]
def dock(run=('Files',)):
    s=''.join(f'<span class="{"run" if n in run else ""}" title="{n}">{ic(i,c)}</span>' for i,c,n in DOCK)
    return f'<div class="dock glass">{s}<span class="dv"></span><span title="Downloads">{ic("down","c9")}</span><span title="Trash">{ic("trash","c6")}</span></div>'
def row(i,t,on=False,right=''):
    return f'<div class="row{" on" if on else ""}">{g(i)}<span>{t}</span>{("<span class=sp></span>"+right) if right else ""}</div>'
TL='<div class="tl"><i></i><i></i><i></i></div>'
def tag(k):
    return {'win':'<span class="tag t-win">Windows</span>','and':'<span class="tag t-and">Android</span>','mac':'<span class="tag t-mac">Mac</span>','lin':'<span class="tag t-lin">Linux</span>'}[k]
def os_(body,cls=''):
    return f'<div class="os {cls}"><div class="wall"></div>{body}</div>'

# ---------- Files window ----------
def files_win(x=110,y=90,w=930,h=570):
    side=TL+'<div class="lab">Favorites</div>'+row('home','Home')+row('display','Desktop')+row('doc','Documents',True)+row('down','Downloads')+row('grid','Apps')+'<div class="lab">Drives</div>'+row('disk','WacOS')+row('win','Windows files')+row('android','Android storage')+row('mac','Mac files')
    items=[('files','c1','Projects'),('files','c1','Invoices'),('files','c1','Photos 2026'),('files','c1','Games'),('files','c1','Android backups'),('doc','c9','Notes.txt'),('doc','c2','Budget.xlsx'),('doc','c4','Report.pdf'),('photos','c7','Holiday.jpg'),('win','c1','setup.exe'),('android','c2','chat.apk'),('mac','c5','Sketch Pad.app')]
    grid=''.join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px;text-align:center">{ic(i,c,"l")}<span>{n}</span></div>' for i,c,n in items)
    main=f'''<div class="tbar"><span class="pill" style="gap:10px">{g("back")}{g("fwd")}</span><span class="b" style="font-size:15px">Documents</span><span class="sp"></span><span class="pill" style="gap:10px">{g("grid")}{g("notes")}</span><span class="pill mut" style="width:190px;justify-content:flex-start">{g("search")}Search</span></div>
<div style="flex:1;display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:26px 12px;padding:18px 22px;align-content:start">{grid}</div>
<div class="mut" style="padding:9px 16px;border-top:1px solid var(--line);font-size:12px;text-align:center">12 items, 148 GB available</div>'''
    return f'<div class="win" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px"><div class="side">{side}</div><div class="main">{main}</div></div>'
def widgets():
    lay=''.join(f'<div class="row" style="padding:5px 0">{ic(i,c,"s")}<span>{n}</span><span class="sp"></span><span class="mut">{s}</span></div>' for i,c,n,s in [('linux','c3','Linux apps','Always on'),('win','c1','Windows apps','Running'),('android','c2','Android apps','Asleep'),('mac','c5','Mac apps','Asleep')])
    return f'''<div style="position:absolute;right:28px;top:60px;width:300px;display:flex;flex-direction:column;gap:16px">
<div class="glass" style="border-radius:24px;padding:18px 20px"><div class="mut b" style="font-size:12px">FRIDAY</div><div style="font-size:44px;font-weight:600;line-height:1.1">25 December</div><div class="mut" style="margin-top:6px">No events today</div></div>
<div class="glass" style="border-radius:24px;padding:18px 20px"><div style="display:flex;justify-content:space-between"><span class="b">Memory</span><span class="mut">1.1 GB of 8 GB</span></div><div class="bar" style="margin:10px 0 6px"><i style="width:14%"></i></div><div class="mut" style="font-size:12px">App layers sleep until you need them.</div></div>
<div class="glass" style="border-radius:24px;padding:14px 20px"><div class="b" style="margin-bottom:4px">App layers</div>{lay}</div></div>'''
desk=mbar('Files')+files_win()+widgets()+dock(('Files','Browser'))
page('Main.dc.html','Desktop with Files',os_(desk))
page('DesktopDark.dc.html','Desktop in dark mode',os_(desk,'dark'))
page('MenuBar.dc.html','Menu bar',f'<div class="os" style="height:40px"><div class="wall"></div>{mbar("Files")}</div>',1440,40)
page('Dock.dc.html','Dock',f'<div class="os" style="width:820px;height:100px"><div class="wall"></div>{dock(("Files","Browser"))}</div>',820,100)

# ---------- Boot ----------
page('Boot.dc.html','Boot screen',f'''<div class="os" style="background:#0a0c11;color:#fff"><div class="ctr" style="gap:36px">{g("logo","width:120px;height:120px;stroke-width:1.4")}<div class="bar" style="width:220px;height:5px;background:rgba(255,255,255,.18)"><i style="width:62%;background:#fff"></i></div></div><div style="position:absolute;left:0;right:0;bottom:48px;text-align:center;color:#b6b8c3">WacOS</div></div>''')

# ---------- Login ----------
page('Login.dc.html','Login screen',os_(f'''<div style="position:absolute;top:14px;right:18px;display:flex;gap:16px;color:#fff">{g("wifi")}{g("batt")}</div>
<div style="position:absolute;top:70px;left:0;right:0;text-align:center;color:#fff;text-shadow:0 2px 14px rgba(0,0,0,.35)"><div style="font-size:22px;font-weight:500">Friday, 25 December</div><div style="font-size:112px;font-weight:600;line-height:1.05">5:42</div></div>
<div class="ctr" style="top:330px;gap:14px;color:#fff;justify-content:flex-start">
<span class="glass" style="width:96px;height:96px;border-radius:50%;display:grid;place-items:center;color:var(--tx)">{g("user","width:48px;height:48px")}</span>
<div style="font-size:20px;font-weight:600;text-shadow:0 2px 10px rgba(0,0,0,.4)">[Your name]</div>
<label class="glass" style="display:flex;align-items:center;gap:8px;width:260px;height:44px;border-radius:999px;padding:0 16px;color:var(--tx)">{g("lock")}<input type="password" aria-label="Password" placeholder="Enter password" style="flex:1;min-width:0;border:0;background:none;font:inherit;font-size:15px;color:inherit;outline:none"></label>
<div style="font-size:13px;text-shadow:0 1px 8px rgba(0,0,0,.5)">Press Enter to sign in</div></div>
<div style="position:absolute;bottom:40px;left:0;right:0;display:flex;justify-content:center;gap:14px"><button class="pill big glass">{g("moon")}Sleep</button><button class="pill big glass">{g("power")}Restart</button><button class="pill big glass">{g("power")}Shut down</button></div>'''))

# ---------- Setup ----------
def lay_card(i,c,t,d,on,extra=''):
    return f'<div class="card" style="display:flex;gap:14px;align-items:flex-start">{ic(i,c)}<div style="flex:1"><div class="b" style="font-size:15px">{t} {extra}</div><div class="mut" style="margin-top:4px">{d}</div></div><span class="sw{" on" if on else ""}"></span></div>'
page('Setup.dc.html','First-run setup',os_(f'''<div class="glass" style="position:absolute;left:250px;top:110px;width:940px;border-radius:28px;padding:40px 44px;background:var(--solid)">
<div class="mut b" style="font-size:12px">STEP 3 OF 5</div><h1 style="font-size:32px;margin-top:6px">Choose what WacOS can run</h1><p class="mut" style="font-size:15px;margin-top:8px;max-width:640px">Each kind of app has its own layer. A layer starts only when you open an app that needs it, so it uses no memory until then. You can change this later in Settings.</p>
<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px;margin-top:28px">
{lay_card('linux','c3','Linux apps','Built in. Runs directly, with nothing extra to start.',True)}
{lay_card('win','c1','Windows apps and games','Runs .exe apps and most games. Games with kernel anti-cheat will not start.',True)}
{lay_card('android','c2','Android apps','Runs .apk apps in their own window, with touch mapped to the mouse.',True)}
{lay_card('mac','c5','Mac apps','Simple apps and command-line tools work. Apps that need Apple graphics do not yet.',False,'<span class="tag t-warn">Experimental</span>')}
</div>
<div style="display:flex;align-items:center;margin-top:34px"><button class="pill big">Back</button><span class="sp"></span><button class="pill big pri">Continue</button></div></div>'''))

# ---------- Launcher ----------
APPS=[('files','c1','Files',''),('web','c7','Browser',''),('mail','c3','Mail',''),('cal','c4','Calendar',''),('notes','c8','Notes',''),('photos','c2','Photos',''),('music','c5','Music',''),
('store','c1','App Store',''),('term','c6','Terminal',''),('settings','c9','Settings',''),('pulse','c2','System Monitor',''),('games','c4','Games',''),('doc','c7','Text Editor',''),('display','c6','Video Player',''),
('photos','c1','Photo Editor','win'),('grid','c3','Office Suite','win'),('games','c6','Game Launcher','win'),('mail','c2','Chat','and'),('music','c4','Podcasts','and'),('mac','c5','Sketch Pad','mac'),('linux','c3','Code Studio','lin')]
cells=''.join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px">{ic(i,c,"l")}<span style="font-weight:500">{n}</span>{tag(k) if k else ""}</div>' for i,c,n,k in APPS)
page('Launcher.dc.html','App launcher',os_(f'''<div style="position:absolute;inset:0;background:rgba(10,14,30,.45);-webkit-backdrop-filter:blur(30px);backdrop-filter:blur(30px)"></div>
<div style="position:absolute;inset:0;color:#fff;display:flex;flex-direction:column;align-items:center;padding-top:64px">
<label class="glass" style="display:flex;align-items:center;gap:8px;width:360px;height:40px;border-radius:999px;padding:0 16px;color:var(--tx)">{g("search")}<input aria-label="Search apps" placeholder="Search apps" style="flex:1;min-width:0;border:0;background:none;font:inherit;font-size:15px;color:inherit;outline:none"></label>
<div style="display:grid;grid-template-columns:repeat(7,minmax(0,1fr));gap:34px 20px;width:1100px;margin-top:54px;font-size:14px">{cells}</div>
<div style="display:flex;gap:8px;margin-top:40px"><i style="width:8px;height:8px;border-radius:50%;background:#fff"></i><i style="width:8px;height:8px;border-radius:50%;background:rgba(255,255,255,.45)"></i></div></div>'''+dock(())))

# ---------- Search ----------
def res(i,c,t,s,on=False,r=''):
    return f'<div class="row{" on" if on else ""}" style="padding:8px 10px;gap:12px">{ic(i,c,"s")}<div><div class="b">{t}</div><div style="font-size:12px;opacity:.8">{s}</div></div><span class="sp"></span>{r}</div>'
page('Search.dc.html','Search',os_(mbar('Files')+f'''<div class="glass" style="position:absolute;left:380px;top:170px;width:680px;border-radius:26px;padding:10px">
<label style="display:flex;align-items:center;gap:12px;padding:10px 12px 14px;border-bottom:1px solid var(--line)">{g("search","width:24px;height:24px")}<input aria-label="Search" value="photo" style="flex:1;min-width:0;border:0;background:none;font:inherit;font-size:24px;color:inherit;outline:none"></label>
<div class="lab">Top result</div>{res('photos','c2','Photos','App',True,'<span>Open</span>')}
<div class="lab">Apps</div>{res('photos','c1','Photo Editor','App',False,tag('win'))}
<div class="lab">Files</div>{res('files','c1','Photos 2026','Folder in Documents')}{res('photos','c7','Holiday.jpg','Image in Documents')}
<div class="lab">Settings</div>{res('settings','c9','Wallpaper','Settings, Desktop and Dock')}
<div class="lab">Web</div>{res('web','c7','Search the web for "photo"','Opens in Browser')}</div>'''+dock(('Files',))))

# ---------- Overview ----------
def thumb(x,y,w,h,t,i,c,k=''):
    return f'''<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px"><div style="height:{h}px;border-radius:14px;background:var(--solid);box-shadow:0 20px 50px rgba(0,0,0,.4);overflow:hidden;display:flex"><div style="width:26%;background:var(--side);padding:10px"><div class="tl" style="transform:scale(.7);transform-origin:left top"><i></i><i></i><i></i></div></div><div style="flex:1;padding:16px;display:flex;flex-direction:column;gap:10px"><div style="height:10px;width:40%;border-radius:9px;background:var(--fill)"></div><div style="flex:1;border-radius:10px;background:var(--card)"></div></div></div>
<div style="display:flex;align-items:center;justify-content:center;gap:8px;margin-top:12px;color:#fff;font-weight:500">{ic(i,c,"s")}{t}{tag(k) if k else ""}</div></div>'''
page('Overview.dc.html','Window overview',os_(f'''<div style="position:absolute;inset:0;background:rgba(10,14,30,.4)"></div>
<div style="position:absolute;top:22px;left:0;right:0;display:flex;justify-content:center;gap:16px;color:#fff;font-size:12px;text-align:center">
<div><div style="width:176px;height:106px;border-radius:12px;border:2px solid #fff;background:linear-gradient(180deg,#1f4f7e,#e59a7c)"></div><div style="margin-top:6px">Desktop 1</div></div>
<div><div style="width:176px;height:106px;border-radius:12px;background:linear-gradient(180deg,#1f4f7e,#e59a7c);opacity:.75"></div><div style="margin-top:6px">Desktop 2</div></div>
<button class="glass" aria-label="Add desktop" style="width:60px;height:106px;border-radius:12px;font-size:28px;color:var(--tx)">+</button></div>
{thumb(90,200,400,250,'Files','files','c1')}{thumb(540,190,420,270,'Browser','web','c7')}{thumb(1010,200,340,250,'Terminal','term','c6','lin')}
{thumb(220,520,380,230,'Photo Editor','photos','c1','win')}{thumb(660,530,200,240,'Chat','mail','c2','and')}{thumb(920,520,360,230,'Sketch Pad','mac','c5','mac')}'''))
