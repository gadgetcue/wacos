import subprocess,time
from playwright.sync_api import sync_playwright
import os,shutil
os.makedirs('n',exist_ok=True)   # screenshots
srv=subprocess.Popen(['python3','-m','http.server','8765','-d',os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
time.sleep(1); errs=[]; log=[]
def ok(name,cond): log.append(('PASS ' if cond else 'FAIL ')+name)
try:
  with sync_playwright() as p:
    b=p.chromium.launch(executable_path=shutil.which('google-chrome'),args=['--no-sandbox'])
    cx=b.new_context(viewport={'width':1440,'height':810},accept_downloads=True)
    pg=cx.new_page()
    pg.add_init_script("""window.SpeechRecognition=window.webkitSpeechRecognition=function(){const r=this;r.start=()=>setTimeout(()=>{r.onresult({resultIndex:0,results:[Object.assign([{transcript:'hello from dictation'}],{isFinal:true})]});},300);r.stop=()=>setTimeout(()=>r.onend&&r.onend(),10);};""")
    pg.on('pageerror',lambda e:errs.append('PAGEERR '+str(e)))
    pg.on('console',lambda m:errs.append('CONSOLE '+m.text) if m.type=='error' else None)
    pg.goto('http://localhost:8765/index.html'); pg.wait_for_timeout(2200); pg.keyboard.press('Enter'); pg.wait_for_timeout(800)
    shot=lambda n: pg.screenshot(path='n/x-'+n+'.png')
    esc=lambda: (pg.keyboard.press('Escape'), pg.wait_for_timeout(150))
    def dock(n): pg.click(f'#dock button[aria-label="{n}"]'); pg.wait_for_timeout(500)
    ok('lens filters applied', pg.evaluate("document.querySelectorAll('[data-lens]').length")>3)
    # folders
    pg.click('#dock button[aria-label="Utilities folder"]'); pg.wait_for_timeout(300); ok('folder opens', pg.query_selector('.dfold') is not None); shot('folder')
    pg.click('.dfold .item:has-text("Calculator")'); pg.wait_for_timeout(500); ok('app opens from folder', pg.query_selector('.win[aria-label="Calculator"]') is not None)
    ok('folder shows running dot', pg.query_selector('#dock button[aria-label="Utilities folder"].run') is not None)
    # genie
    pg.click('.win.front .tl button >> nth=1'); pg.wait_for_timeout(200); ok('genie strips', pg.query_selector('.genie .gstrip') is not None); shot('genie'); pg.wait_for_timeout(700)
    ok('genie cleaned up', pg.query_selector('.genie') is None and pg.query_selector('#dock .thumb') is not None)
    pg.click('#dock button:has(.thumb)'); pg.wait_for_timeout(250); shot('genie-back'); pg.wait_for_timeout(600)
    ok('restored visible', pg.evaluate("getComputedStyle(document.querySelector('.win[aria-label=Calculator]')).visibility")=='visible')
    # drag to folder: notes onto calendar
    a=pg.query_selector('#dock button[data-app="notes"]').bounding_box(); c=pg.query_selector('#dock button[data-app="calendar"]').bounding_box()
    pg.mouse.move(a['x']+a['width']/2,a['y']+a['height']/2); pg.mouse.down(); pg.mouse.move(c['x']+c['width']/2,c['y']+c['height']/2,steps=8); pg.mouse.up(); pg.wait_for_timeout(400)
    ok('drag onto icon makes folder', pg.evaluate('Object.keys(state.folders).length')==2); shot('newfolder')
    pg.keyboard.type('Work'); pg.keyboard.press('Enter'); pg.wait_for_timeout(200); ok('rename folder', pg.query_selector('#dock button[aria-label="Work folder"]') is not None)
    esc(); pg.click('#dock button[aria-label="Work folder"]', button='right'); pg.click('.menu button:has-text("Ungroup")'); pg.wait_for_timeout(200); ok('ungroup', pg.query_selector('#dock button[data-app="notes"]') is not None)
    # stage manager
    dock('Files'); dock('Notes')
    pg.click('#mbar button:has-text("View")'); pg.click('.menu button:has-text("Stage Manager")'); pg.wait_for_timeout(500)
    ok('stage: two staged', len(pg.query_selector_all('.win.staged'))==2); shot('stage')
    f0=pg.get_attribute('.win.front','aria-label'); pg.click('.win.staged >> nth=0'); pg.wait_for_timeout(500); ok('stage: click swaps', pg.get_attribute('.win.front','aria-label')!=f0); shot('stage2')
    pg.evaluate("state.stage=false;applyLook()"); pg.wait_for_timeout(400); ok('stage off', len(pg.query_selector_all('.win.staged'))==0)
    # cc resize
    pg.click('#mbar button[aria-label="Control Center"]'); pg.wait_for_timeout(300); ok('new tiles', pg.query_selector('.cc button[aria-label="Stage Manager"]') is not None and pg.query_selector('.cc button[aria-label="Screenshot"]') is not None)
    pg.click('.cc button:has-text("Edit Controls")'); pg.wait_for_timeout(300)
    hd=pg.query_selector('.cc .hold:has(button[aria-label="Wi-Fi"]) .rz').bounding_box()
    pg.mouse.move(hd['x']+10,hd['y']+10); pg.mouse.down(); pg.mouse.move(hd['x']+150,hd['y']+12,steps=5); pg.mouse.up(); pg.wait_for_timeout(300)
    ok('resize to wide', pg.evaluate('state.ccSize.wifi')=='w')
    hd=pg.query_selector('.cc .hold:has(button[aria-label="Wi-Fi"]) .rz').bounding_box()
    pg.mouse.move(hd['x']+10,hd['y']+10); pg.mouse.down(); pg.mouse.move(hd['x']+12,hd['y']+90,steps=5); pg.mouse.up(); pg.wait_for_timeout(300)
    ok('resize to large', pg.evaluate('state.ccSize.wifi')=='l'); shot('cc-resize')
    pg.click('.cc button:has-text("Done")'); pg.wait_for_timeout(200); shot('cc-sized'); esc()
    # screenshot
    with pg.expect_download() as d:
        pg.keyboard.press('Control+Shift+Digit3')
    dl=d.value; dl.save_as('n/x-capture.png'); pg.wait_for_timeout(600)
    ok('screenshot downloaded', dl.suggested_filename.startswith('Screenshot') and dl.suggested_filename.endswith('.png'))
    ok('screenshot in Files', pg.evaluate("FS.kids[0].kids.some(f=>f.kind==='png')")); shot('shot-thumb')
    pg.click('.shotthumb'); pg.wait_for_timeout(500); ok('opens in Preview', pg.query_selector('.win[aria-label="Preview"] img') is not None); shot('viewer')
    pg.keyboard.press('Control+Shift+Digit5'); pg.wait_for_timeout(300); ok('shot bar', pg.query_selector('.shotbar') is not None); shot('shotbar')
    with pg.expect_download() as d:
        pg.click('.shotbar button[aria-label="Window"]')
    d.value.save_as('n/x-capture-win.png')
    pg.keyboard.press('Control+Shift+Digit4'); pg.wait_for_timeout(300)
    with pg.expect_download() as d:
        pg.mouse.move(400,200); pg.mouse.down(); pg.mouse.move(900,500,steps=4); pg.mouse.up()
    d.value.save_as('n/x-capture-area.png')
    # record
    pg.evaluate("void Extras.record()"); pg.wait_for_timeout(2500); ok('recording shows in island and bar', 'Recording' in pg.inner_text('.island') and pg.query_selector('#mbar .recstop') is not None); shot('recording')
    with pg.expect_download() as d:
        pg.click('#mbar .recstop')
    d.value.save_as('n/x-rec.webm'); pg.wait_for_timeout(500)
    import os; ok('recording file has data', os.path.getsize('n/x-rec.webm')>2000)
    # dictation
    for w in pg.evaluate("WM.list().length") and range(pg.evaluate("WM.list().length")): pg.evaluate("WM.close(WM.list()[0])")
    pg.wait_for_timeout(300); dock('Notes'); pg.click('.win[aria-label="Notes"] textarea'); pg.keyboard.press('Control+End'); pg.keyboard.press('F5'); pg.wait_for_timeout(150); ok('dictation bubble', pg.query_selector('.dict') is not None); shot('dictation'); pg.wait_for_timeout(500)
    ok('dictated text inserted', 'hello from dictation' in pg.evaluate("document.querySelector('.win[aria-label=Notes] textarea').value"))
    pg.keyboard.press('F5'); pg.wait_for_timeout(200); ok('dictation stops', pg.query_selector('.dict') is None)
    # phone
    pg.evaluate("WM.open('settings',{pane:'Phone'})"); pg.wait_for_timeout(500); pg.click('button:has-text("Pair a Phone")'); pg.wait_for_timeout(300); shot('pair'); pg.click('.sheet button:has-text("Pair")'); pg.wait_for_timeout(3000)
    ok('phone banner with reply', pg.query_selector('.banner.reply .pbadge') is not None); shot('phone-banner')
    pg.fill('.banner.reply input','On my way'); pg.keyboard.press('Enter'); pg.wait_for_timeout(400); ok('reply sent', 'On my way' in pg.inner_text('.banner')); shot('phone-pane')
    # standby
    pg.wait_for_timeout(4500); pg.keyboard.press('F6'); pg.wait_for_timeout(500); ok('standby', pg.query_selector('.standby .face') is not None); shot('standby0')
    pg.keyboard.press('ArrowRight'); pg.wait_for_timeout(300); shot('standby1'); pg.keyboard.press('ArrowRight'); pg.wait_for_timeout(300); shot('standby2')
    pg.evaluate("state.night=true"); pg.keyboard.press('ArrowRight'); pg.wait_for_timeout(300); shot('standby-red'); pg.evaluate("state.night=false")
    pg.mouse.click(700,400); pg.wait_for_timeout(500); ok('standby exits', pg.query_selector('.standby') is None)
    for pn in ['Stage Manager','StandBy','Keyboard & Dictation','Screenshots']:
        pg.evaluate(f"WM.open('settings',{{pane:'{pn}'}})"); pg.wait_for_timeout(250); ok('pane '+pn, pn in pg.inner_text('.win[aria-label="System Settings"] h1'))
    shot('pane-shots')
    b.close()
except Exception as e:
  print('EXC',str(e)[:300])
finally:
  srv.terminate()
print('\n'.join(log)); print('\n'.join(errs[:10]) or 'no errors')
