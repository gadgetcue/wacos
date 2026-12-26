"""Build the static mockups from the live web preview.

Each board is a frozen copy of the preview's page in one state, so the
mockups and the preview cannot drift apart. Run from the repo root:

    python3 docs/design/mockups/build/snap.py

Needs Playwright and Chrome. Writes *.dc.html, wacos.css and canvas.json
into the mockups folder next to build/.
"""
import json, os, subprocess, sys, time
from playwright.sync_api import sync_playwright

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get('MOCK_OUT', os.path.dirname(HERE))
WEB = os.environ.get('WEB_DIR', os.path.abspath(os.path.join(HERE, '..', '..', '..', '..', 'web')))
CHROME = os.environ.get('CHROME', '/usr/bin/google-chrome')
W, H = 1440, 900

HEAD = '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>%s</title>
<script src="./support.js"></script>
<link rel="stylesheet" href="./wacos.css">
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
body{margin:0}
</style>
</helmet>
'''
TAIL = '''
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":%d,"height":%d}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
'''

SERIALIZE = '''(o) => {
  document.querySelectorAll('input').forEach((i) => { if (i.type !== 'password') i.setAttribute('value', i.value); });
  const os = document.querySelector('#os').cloneNode(true);
  os.querySelectorAll('[hidden]').forEach((e) => e.remove());
  (o.drop || []).forEach((s) => os.querySelectorAll(s).forEach((e) => e.remove()));
  os.style.width = o.w + 'px'; os.style.height = o.h + 'px';
  return os.outerHTML;
}'''
SETUP = '''() => {
  const row = (i, c, t, d, on) => h('div', { class: 'srow', style: 'text-align:left' }, ic(i, c, 's'), h('div', { style: 'flex:1' }, h('div', { class: 'b' }, t), h('div', { class: 'mut sm' }, d)), toggle(on, t, () => {}));
  const sheet = h('div', { class: 'sheet glass panel', style: 'width:520px' }, h('div', { style: 'display:flex;justify-content:center' }, svg('logo', 'biglogo')),
    h('h1', { style: 'font-size:22px;margin-top:10px' }, 'Welcome to WacOS'), h('p', { class: 'mut', style: 'margin:6px 0 16px' }, 'Choose which kinds of apps you want to run. You can change this later in System Settings.'),
    h('div', { class: 'grp' }, row('linux', 'c3', 'Linux apps', 'Built in, always available.', true), row('win', 'c1', 'Windows apps and games', 'Starts when you open a .exe file.', true), row('android', 'c2', 'Android apps', 'Starts when you open a .apk file.', true), row('mac', 'c5', 'Mac apps', 'Experimental. Starts when you open a .dmg file.', false)),
    h('div', { style: 'display:flex;gap:12px;margin-top:20px' }, h('button', { class: 'pill big', style: 'flex:1' }, 'Back'), h('button', { class: 'pill big pri', style: 'flex:1' }, 'Continue')));
  document.querySelector('#layer').append(h('div', { class: 'scrim light' }, sheet));
}'''

def desk(pg):
    pg.keyboard.press('Enter'); pg.wait_for_timeout(700)
def dock(pg, n):
    pg.click(f'#dock button[aria-label="{n}"]'); pg.wait_for_timeout(450)
def mb(pg, n):
    pg.click(f'#mbar button[aria-label="{n}"]'); pg.wait_for_timeout(350)
def js(code, wait=400):
    return lambda pg: (pg.evaluate(code), pg.wait_for_timeout(wait))
def seq(*fns):
    def run(pg):
        for f in fns: f(pg)
    return run
files = lambda pg: dock(pg, 'Files')
def mixed(pg):
    pg.evaluate("state.layers.mac = true; ['photoeditor','chat','sketch','code'].forEach((id) => { if (!isInstalled(id)) state.installed.push(id); }); emit('apps')")
    for a in ['photoeditor', 'chat', 'sketch', 'code']:
        pg.evaluate(f"WM.open('{a}')"); pg.wait_for_timeout(1000)
    for b in pg.query_selector_all('.banner'): b.evaluate('e => e.remove()')
    pg.evaluate("""WM.list().forEach((w, i) => { const p = [[350, 46], [1096, 46], [350, 430], [830, 456]][i]; w.el.style.left = p[0] + 'px'; w.el.style.top = p[1] + 'px'; })"""); pg.wait_for_timeout(300)
def installer(pg):
    files(pg); pg.click('.side button:has-text("Downloads")'); pg.dblclick('.item:has-text("setup.exe")'); pg.wait_for_timeout(400)
def dmg(pg):
    pg.evaluate("state.layers.mac = true"); files(pg); pg.click('.side button:has-text("Downloads")'); pg.dblclick('.item:has-text("Sketch Pad.dmg")'); pg.wait_for_timeout(1600)
    for b in pg.query_selector_all('.banner'): b.evaluate('e => e.remove()')
def stack(pg):
    files(pg); pg.click('.side button:has-text("Documents")'); pg.click('.item:has-text("Holiday.jpg")', button='right'); pg.click('.menu button:has-text("Move to Trash")')
    dock(pg, 'Notes'); pg.click('.win.front .tl button >> nth=1'); pg.wait_for_timeout(600)
    pg.click('#dock button[data-id="downloads"]'); pg.wait_for_timeout(400)
def overview(pg):
    for a in ['files', 'notes', 'calendar', 'calc', 'reminders', 'terminal']: pg.evaluate(f"WM.open('{a}')"); pg.wait_for_timeout(450)
    pg.keyboard.press('F3'); pg.wait_for_timeout(700)
def apps(pg):
    dock(pg, 'Reminders'); pg.evaluate("WM.open('calc')"); pg.wait_for_timeout(450)
    for k in ['7', '×', '6', '=']: pg.click(f'.calc button:text-is("{k}")')
    pg.evaluate("WM.list().forEach((w, i) => { w.el.style.left = [380, 1060][i] + 'px'; w.el.style.top = '200px'; })"); pg.wait_for_timeout(300)
def settings(pane):
    return lambda pg: (pg.evaluate(f"WM.open('settings', {{ pane: '{pane}' }})"), pg.wait_for_timeout(500))

def stage(pg):
    for a in ['files', 'notes', 'calendar', 'calc']: pg.evaluate(f"WM.open('{a}')"); pg.wait_for_timeout(450)
    pg.evaluate("state.stage = true; applyLook()"); pg.wait_for_timeout(600)
def genie(pg):
    pg.evaluate("WM.open('calendar')"); pg.wait_for_timeout(500); pg.evaluate("setTimeout(() => WM.minimize(WM.front()), 0)"); pg.wait_for_timeout(290)
def ccsize(pg):
    pg.evaluate("state.ccSize = { wifi: 'l', dark: 'w', media: 'w' }"); mb(pg, 'Control Center'); pg.click('.cc button:has-text("Edit Controls")'); pg.wait_for_timeout(300)
def phone(pg):
    pg.evaluate("state.phone.paired = true; WM.open('settings', { pane: 'Phone' })"); pg.wait_for_timeout(500); pg.evaluate("Extras.phoneSample(0)"); pg.wait_for_timeout(400)
def dictation(pg):
    pg.evaluate("window.SpeechRecognition = window.webkitSpeechRecognition = function () { this.start = () => {}; this.stop = () => {}; }")
    dock(pg, 'Notes'); pg.click('.win[aria-label="Notes"] textarea'); pg.keyboard.press('F5'); pg.wait_for_timeout(300)
def standby(page):
    return seq(desk, js(f"setPref('sbnight', false); setPref('sbpage', {page}); Extras.standBy()", 500))

# file, title, steps (None = stay on that early screen), row, extra options
BOARDS = [
  ('Boot', 'Boot screen', 'boot', 0, {}),
  ('Login', 'Login screen', 'login', 0, {}),
  ('Setup', 'First-run setup', seq(desk, js('(' + SETUP + ')()')), 0, {'drop': ['#widgets']}),
  ('Main', 'Desktop with Files', seq(desk, files), 1, {}),
  ('DesktopDark', 'Desktop, light appearance', seq(desk, js("state.theme = 'light'; applyLook()"), files), 1, {}),
  ('Launcher', 'Applications panel', seq(desk, lambda pg: dock(pg, 'Applications')), 1, {}),
  ('Search', 'Search', seq(desk, lambda pg: mb(pg, 'Search'), lambda pg: (pg.keyboard.type('photo'), pg.wait_for_timeout(300))), 1, {}),
  ('Overview', 'Mission Control', seq(desk, overview), 1, {}),
  ('Stack', 'Dock: Downloads fan, minimized window, Trash', seq(desk, stack), 1, {}),
  ('ControlCenter', 'Control Center', seq(desk, lambda pg: mb(pg, 'Control Center')), 2, {}),
  ('EditControls', 'Control Center, Edit Controls', seq(desk, lambda pg: mb(pg, 'Control Center'), lambda pg: (pg.click('.cc button:has-text("Edit Controls")'), pg.wait_for_timeout(300))), 2, {}),
  ('Island', 'Island, opened', seq(desk, lambda pg: (pg.click('.island'), pg.wait_for_timeout(450))), 2, {}),
  ('Wifi', 'Menu bar panel: Wi-Fi', seq(desk, lambda pg: mb(pg, 'Wi-Fi')), 2, {}),
  ('Banner', 'Notification banner and Notifications panel', seq(desk, js("notify('store', 'c1', 'App Store', 'Chat is ready', 'The Android app finished installing.')"), lambda pg: mb(pg, 'Notifications')), 2, {}),
  ('Widgets', 'Widget gallery', seq(desk, js('Shell.editWidgets()')), 2, {}),
  ('Settings', 'Settings, Appearance', seq(desk, settings('Appearance')), 3, {}),
  ('SettingsDock', 'Settings, Dock', seq(desk, settings('Dock')), 3, {}),
  ('SettingsCompat', 'Settings, App Compatibility', seq(desk, settings('App Compatibility')), 3, {}),
  ('Monitor', 'Activity Monitor', seq(desk, files, js("WM.open('monitor')", 600)), 3, {}),
  ('Store', 'App Store', seq(desk, lambda pg: dock(pg, 'App Store')), 4, {}),
  ('Mixed', 'Apps from four platforms', seq(desk, mixed), 4, {}),
  ('Installer', 'Opening a Windows installer', seq(desk, installer), 4, {}),
  ('Dmg', 'Installing a Mac app from a disk image', seq(desk, dmg), 4, {}),
  ('Apps', 'Reminders and Calculator', seq(desk, apps), 4, {}),
  ('Stage', 'Stage Manager', seq(desk, stage), 5, {}),
  ('Genie', 'Genie effect, part way into the Dock', seq(desk, genie), 5, {}),
  ('Folder', 'App folder in the Dock', seq(desk, lambda pg: dock(pg, 'Utilities folder')), 5, {}),
  ('CCSize', 'Control Center tiles in three sizes', seq(desk, ccsize), 5, {}),
  ('ShotBar', 'Screenshot and recording toolbar', seq(desk, files, js('Extras.shotBar()')), 5, {}),
  ('Dictation', 'Dictation', seq(desk, dictation), 5, {}),
  ('Phone', 'Phone notification with reply', seq(desk, phone), 6, {}),
  ('StandBy', 'StandBy, clock and calendar', standby(0), 6, {}),
  ('StandByPhoto', 'StandBy, photo', standby(1), 6, {}),
  ('StandByClock', 'StandBy, large clock', standby(2), 6, {}),
  ('MenuBar', 'Menu bar and island', seq(desk), 7, {'w': 1440, 'h': 64, 'drop': ['#widgets', '#dock']}),
  ('Dock', 'Dock', seq(desk, lambda pg: (pg.evaluate("WM.open('files')"), pg.wait_for_timeout(500), pg.evaluate("document.querySelector('#windows').replaceChildren()"))), 7, {'w': 820, 'h': 110, 'drop': ['#widgets', '#mbar', '.island', '#windows']}),
]
ROWS = ['1. Starting up', '2. The desktop and Dock', '3. Menu bar, island and panels', '4. System Settings and tools', '5. Apps from every platform', '6. Stage Manager, genie, folders, capture and dictation', '7. Phone notifications and StandBy', '8. Shared parts']

def main():
    srv = subprocess.Popen([sys.executable, '-m', 'http.server', '8766', '-d', WEB], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1)
    boards, order, col, errs = {}, [], {}, []
    try:
        with sync_playwright() as p:
            b = p.chromium.launch(executable_path=CHROME, args=['--no-sandbox'])
            for name, title, steps, row, opt in BOARDS:
                ctx = b.new_context(viewport={'width': W, 'height': H}); pg = ctx.new_page()
                pg.on('pageerror', lambda e, n=name: errs.append(n + ': ' + str(e)))
                pg.goto('http://localhost:8766/index.html')
                if steps == 'boot': pg.wait_for_timeout(700)
                else:
                    pg.wait_for_timeout(2300)
                    if steps != 'login': steps(pg)
                w, h = opt.get('w', W), opt.get('h', H)
                html = pg.evaluate(SERIALIZE, {'w': w, 'h': h, 'drop': opt.get('drop', [])})
                open(os.path.join(OUT, name + '.dc.html'), 'w').write(HEAD % title + html + TAIL % (w, h))
                x = col.get(row, 0); col[row] = x + w + 80
                boards[name + '.dc.html'] = {'x': x, 'y': row * 1300, 'w': w, 'h': h, 'title': title}; order.append(name + '.dc.html')
                ctx.close()
            b.close()
    finally:
        srv.terminate()
    css = open(os.path.join(WEB, 'css', 'wacos.css')).read()
    css += '\n/* mockup boards: the desktop is a fixed-size box inside each board, not the whole page */\nhtml,body{height:auto;overflow:visible;background:transparent}\n#os{position:relative;inset:auto}\n'
    open(os.path.join(OUT, 'wacos.css'), 'w').write(css)
    notes = {'t%d' % i: {'x': 0, 'y': i * 1300 - 300, 'text': t, 'kind': 'title1', 'w': 240, 'maxW': max(col.get(i, 1520) - 80, 1440)} for i, t in enumerate(ROWS)}
    canvas = {'v': 3, 'attachments': {}, 'createdOnFiles': {'v': 1, 'at': '2026-12-25T17:40:00Z'}, 'title': 'WacOS look and screens', 'launch': {'view': 'canvas'}, 'pages': [], 'boards': boards, 'order': order, 'notes': notes, 'designSystems': []}
    json.dump(canvas, open(os.path.join(OUT, 'canvas.json'), 'w'))
    print(len(order), 'boards;', '\n'.join(errs) or 'no page errors')

if __name__ == '__main__':
    main()
