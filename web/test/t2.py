import sys,subprocess,time
from playwright.sync_api import sync_playwright
import os,shutil
os.makedirs('n',exist_ok=True)   # screenshots
srv=subprocess.Popen(['python3','-m','http.server','8765','-d',os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
time.sleep(1); errs=[]; log=[]
def ok(name,cond): log.append(('PASS ' if cond else 'FAIL ')+name)
try:
  with sync_playwright() as p:
    b=p.chromium.launch(executable_path=shutil.which('google-chrome'),args=['--no-sandbox'])
    pg=b.new_page(viewport={'width':1440,'height':810})
    pg.on('pageerror',lambda e:errs.append('PAGEERR '+str(e)))
    pg.on('console',lambda m:errs.append('CONSOLE '+m.text+' '+str(m.location.get('url',''))) if m.type=='error' else None)
    pg.goto('http://localhost:8765/index.html'); pg.wait_for_timeout(2200)
    pg.screenshot(path='n/01-login.png')
    pg.keyboard.press('Enter'); pg.wait_for_timeout(800)
    shot=lambda n: pg.screenshot(path='n/'+n+'.png')
    esc=lambda: (pg.keyboard.press('Escape'), pg.wait_for_timeout(150))
    def dock(n): pg.click(f'#dock button[aria-label="{n}"]'); pg.wait_for_timeout(500)
    mb=lambda n: (pg.click(f'#mbar button[aria-label="{n}"]'), pg.wait_for_timeout(300))
    shot('02-desktop')
    pg.click('#wall', button='right', position={'x':700,'y':300}); pg.wait_for_timeout(200); ok('desktop context menu', pg.query_selector('.menu button:has-text("Edit Widgets")') is not None); esc()
    pg.click('.wd.timer', button='right'); pg.wait_for_timeout(200); pg.click('.menu button:has-text("Medium")'); pg.wait_for_timeout(200); ok('widget resize', pg.query_selector('.wd.timer.m') is not None)
    pg.click('.wd.timer', button='right'); pg.wait_for_timeout(200); pg.click('.menu button:has-text("Small")'); pg.wait_for_timeout(200)
    # control center
    mb('Control Center'); shot('03-cc')
    pg.click('.cc button[aria-label="Dark Mode"]'); pg.wait_for_timeout(300); ok('dark mode tile switches to light', not pg.evaluate("document.querySelector('#os').classList.contains('dark')")); shot('04-light-cc')
    pg.click('.cc button[aria-label="Dark Mode"]'); pg.wait_for_timeout(200)
    pg.click('.cc button[aria-label="Timer"]'); pg.wait_for_timeout(1300); ok('timer tile starts timer, island shows it', 'Timer' in pg.inner_text('.island'))
    pg.click('.cc button[aria-label="Timer"]'); pg.wait_for_timeout(200)
    pg.click('.cc button:has-text("Edit Controls")'); pg.wait_for_timeout(300); shot('05-cc-edit')
    n0=pg.evaluate('state.cc.length'); pg.click('.cc .rm >> nth=3'); pg.wait_for_timeout(200); ok('edit controls: remove', pg.evaluate('state.cc.length')==n0-1)
    pg.click('.ccadd button >> nth=0'); pg.wait_for_timeout(200); ok('edit controls: add', pg.evaluate('state.cc.length')==n0)
    pg.click('.cc button:has-text("Reset to Default")'); pg.click('.cc button:has-text("Done")'); esc()
    # menu bar panels
    for n in ['Wi-Fi','Sound','Battery','Weather','Date and time','Notifications']:
        mb(n); ok('panel '+n, pg.query_selector('.panelpop') is not None); shot('06-panel-'+n.split()[0].lower()); esc()
    # island
    pg.click('.island'); pg.wait_for_timeout(400); shot('07-island')
    for t in ['Notifications','Clipboard','Assistant']:
        pg.click(f'.isl .tabs button[aria-label="{t}"]'); pg.wait_for_timeout(150)
    pg.keyboard.type('open notes'); pg.keyboard.press('Enter'); pg.wait_for_timeout(1000); shot('08-island-assistant')
    ok('assistant opened Notes', pg.query_selector('.win[aria-label="Notes"]') is not None)
    # launcher
    dock('Applications'); shot('09-launchpad'); pg.click('.chip:has-text("Utilities")'); pg.wait_for_timeout(200)
    pg.click('.lgrid .item:has-text("Calculator")'); pg.wait_for_timeout(500)
    for k in ['7','×','6','=']: pg.click(f'.calc button:text-is("{k}")')
    ok('calc 7x6=42', '42' in pg.inner_text('.win[aria-label="Calculator"]')); shot('10-calc')
    # files, trash, install
    dock('Files'); shot('11-files')
    pg.click('.side button:has-text("Documents")'); pg.click('.item:has-text("Notes.txt")', button='right'); pg.wait_for_timeout(200); shot('12-context')
    pg.click('.menu button:has-text("Move to Trash")'); pg.wait_for_timeout(300); ok('move to trash', pg.query_selector('#dock button[aria-label="Trash (1)"]') is not None)
    pg.click('#dock button[data-id="trash"]'); pg.wait_for_timeout(400); pg.dblclick('.item:has-text("Notes.txt")'); pg.wait_for_timeout(300); ok('put back', pg.query_selector('#dock button[aria-label="Trash"]') is not None)
    pg.click('.side button:has-text("Downloads")'); pg.dblclick('.item:has-text("setup.exe")'); pg.wait_for_timeout(300); shot('13-install')
    pg.click('.sheet button:has-text("Install")'); pg.wait_for_timeout(500)
    pg.dblclick('.item:has-text("Sketch Pad.dmg")'); pg.wait_for_timeout(600)
    if pg.query_selector('.sheet'): pg.click('.sheet .pri'); pg.wait_for_timeout(1500)
    shot('14-dmg'); pg.click('button:has-text("Install for Me")'); pg.wait_for_timeout(1500); ok('dmg install opens Sketch Pad', pg.query_selector('.win[aria-label="Sketch Pad"]') is not None)
    # downloads stack
    pg.click('#dock button[data-id="downloads"]'); pg.wait_for_timeout(300); ok('downloads stack', pg.query_selector('.stack') is not None); shot('15-stack'); esc()
    # minimize into dock
    pg.click('.win.front .tl button >> nth=1'); pg.wait_for_timeout(600); ok('minimized thumb in dock', pg.query_selector('#dock .thumb') is not None); shot('16-minimized')
    pg.click('#dock button:has(.thumb)'); pg.wait_for_timeout(400)
    # dock context + reorder
    pg.click('#dock button[data-app="notes"]', button='right'); pg.wait_for_timeout(200); shot('17-dock-menu'); esc()
    before=pg.evaluate('state.pinned.join()'); a=pg.query_selector('#dock button[data-app="notes"]').bounding_box(); c=pg.query_selector('#dock button[data-app="calendar"]').bounding_box(); pg.mouse.move(a['x']+a['width']/2,a['y']+a['height']/2); pg.mouse.down(); pg.mouse.move(a['x']+a['width']/2+10,a['y']+10,steps=3); pg.mouse.move(c['x']+c['width']/2,c['y']+c['height']/2,steps=8); pg.wait_for_timeout(100); pg.mouse.up(); pg.wait_for_timeout(300); ok('dock reorder', pg.evaluate('state.pinned.join()')!=before)
    pg.hover('#dock button[data-app="photos"]'); pg.wait_for_timeout(250); shot('18-magnify')
    # settings: every pane
    dock('System Settings'); pg.wait_for_timeout(300)
    names=pg.evaluate('SETTINGS_ALL.map(x=>x[0])')
    for name in names:
        pg.click(f'.win[aria-label="System Settings"] .side button.row:text-is("{name}")'); pg.wait_for_timeout(60)
        ok('settings pane '+name, pg.inner_text('.win[aria-label="System Settings"] h1')==name)
        if name in ('Dock','Appearance','Control Center','App Compatibility'): shot('19-settings-'+name.split()[0].lower())
    # widgets
    pg.evaluate('Shell.editWidgets()'); pg.wait_for_timeout(400); shot('20-widget-gallery')
    n0=pg.evaluate('state.widgets.length'); pg.click('.wgal .kinds button:has-text("World Clock")'); pg.click('.wgal .prev > button >> nth=0'); pg.wait_for_timeout(300); ok('add widget', pg.evaluate('state.widgets.length')==n0+1)
    pg.click('.wgal button:has-text("Done")'); pg.wait_for_timeout(200)
    pg.click('.banner') if pg.query_selector('.banner') else None
    # reminders, monitor, store, terminal, spotlight, mission control
    dock('Reminders'); pg.fill('.win[aria-label="Reminders"] form input','Buy milk'); pg.keyboard.press('Enter'); pg.wait_for_timeout(300); ok('reminder added', 'Buy milk' in pg.inner_text('.win[aria-label="Reminders"]')); shot('21-reminders')
    dock('App Store'); pg.click('.win[aria-label="App Store"] button:has-text("Get") >> nth=0'); pg.wait_for_timeout(1300); shot('22-store')
    pg.click('#dock button[aria-label="Utilities folder"]'); pg.wait_for_timeout(300); pg.click('.dfold .item:has-text("Terminal")'); pg.wait_for_timeout(500); pg.keyboard.type('layers'); pg.keyboard.press('Enter'); pg.wait_for_timeout(300)
    mb('Search'); pg.keyboard.type('activity'); pg.wait_for_timeout(300); shot('23-search'); pg.keyboard.press('Enter'); pg.wait_for_timeout(800); ok('spotlight opens Activity Monitor', pg.query_selector('.win[aria-label="Activity Monitor"]') is not None); shot('24-monitor')
    pg.keyboard.press('F3'); pg.wait_for_timeout(600); shot('25-mission'); pg.keyboard.press('F3'); pg.wait_for_timeout(400)
    pg.click('#mbar .lg'); pg.wait_for_timeout(200); shot('26-menu'); esc()
    w=pg.query_selector('.win.front'); bx=w.bounding_box()
    pg.mouse.move(bx['x']+bx['width']/2,bx['y']+16); pg.mouse.down(); pg.mouse.move(bx['x']+bx['width']/2+120,bx['y']+86,steps=5); pg.mouse.up()
    b2=w.bounding_box(); ok('window drag', abs(b2['x']-bx['x']-120)<2 and abs(b2['y']-bx['y']-70)<2)
    pg.click('.win.front .tl button >> nth=2'); pg.wait_for_timeout(400); shot('27-zoomed'); pg.click('.win.front .tl button >> nth=2')
    # light mode full look
    pg.evaluate("state.theme='light';applyLook()"); pg.wait_for_timeout(300); mb('Control Center'); shot('28-light'); esc(); pg.evaluate("state.theme='dark';applyLook()")
    # notification banner
    pg.evaluate("notify('bell','c4','Demo','Banner test','This is how a notification banner looks.')"); pg.wait_for_timeout(400); shot('29-banner')
    # mobile
    m=b.new_page(viewport={'width':390,'height':800}); m.on('pageerror',lambda e:errs.append('M PAGEERR '+str(e)))
    m.goto('http://localhost:8765/index.html'); m.wait_for_timeout(2200); m.keyboard.press('Enter'); m.wait_for_timeout(600)
    m.screenshot(path='n/30-mobile.png'); m.click('#dock button[aria-label="System Settings"]'); m.wait_for_timeout(600); m.screenshot(path='n/31-mobile-settings.png')
    ok('mobile no horizontal scroll', m.evaluate('document.documentElement.scrollWidth<=390'))
    b.close()
except Exception as e:
  print('EXC',str(e)[:600])
finally:
  srv.terminate()
print('\n'.join(l for l in log if l.startswith('FAIL')) or 'all checks pass', len(log), 'last:', log[-1] if log else '')
print('\n'.join(errs) or 'no errors')
