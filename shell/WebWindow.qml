import QtQuick
import QtQuick.Effects
import Quickshell
import QtWebEngine
import "lib/WebScripts.js" as Scripts

// One window of the Web app, after Safari on macOS 27.3: a glass toolbar of round buttons with
// the address field in the middle, tabs under it (or inside it, or down the left side), a
// sidebar for Tab Groups, bookmarks, the Reading List and history, a Start Page, Reader,
// a tab overview, private windows, and the usual keys with Ctrl standing for Command.
AppWindow {
	id: win
	required property var store
	property bool priv: false           // a Private Browsing window
	property bool main: false           // the window whose tabs come back next time
	property string appUrl: ""          // set for a web app window: one site, a slim toolbar
	property var startUrls: []
	signal wantWindow(var o)            // ask the app for another window: { priv, urls, app, prof }
	property var pip: null              // the app's Picture in Picture window
	property string settingsPane: "general"
	function openSettings(pane) { settingsPane = pane; settingsOpen = true }
	// Picture in Picture: the tab's page moves into a small window that floats over everything.
	function startPip(p) {
		if (!p || !pip) return
		if (pip.page && pip.page !== p) pip.end()
		p.run(Scripts.pipStart, r => { if (!r) { say("There is no video on this page"); return } pip.begin(p, r) })
	}
	function loginFocused(p) {
		if (p !== page || priv || pop !== "" || !store.opt("passwords") || store.loginsFor(p.host).length === 0) return
		openPop("keys", keyBtn)
	}

	quitOnClose: false
	title: appUrl !== "" ? (cur && cur.title !== "" ? cur.title : "Web App") : cur && cur.url !== "" ? (cur.title || store.host(cur.url)) : priv ? "Private Browsing" : "Start Page"
	implicitWidth: 1180
	implicitHeight: 760
	minimumSize: Qt.size(560, 400)

	// ---------- tabs ----------
	component TabState: QtObject {
		property int uid: 0
		property string title: ""
		property string url: ""           // "" = the Start Page
		property string icon: ""
		property bool pinned: false
		property bool muted: false
		property bool audible: false
		property bool loading: false
		property int progress: 0
		property var page: null           // made when the tab is first shown
		property string thumb: ""
		property var grab: null
		property double used: 0
	}
	Component { id: tabComp; TabState {} }
	Component { id: pageComp; WebPage {} }

	property var tabs: []
	property int current: 0
	readonly property var cur: tabs[current] || null
	readonly property var page: cur ? cur.page : null
	property string groupId: ""          // "" = the window's own tabs, else a Tab Group
	property var plainSaved: []
	property int nextUid: 1
	property bool busy: false
	property var shownTab: null

	readonly property string layout: appUrl !== "" ? "app" : store.opt("layout")
	readonly property bool compact: layout === "compact"
	readonly property bool vertical: layout === "vertical"
	property bool sidebar: false
	property string sideTab: "groups"    // groups, bookmarks, reading or history
	property bool overview: false
	property bool settingsOpen: false
	property bool findOpen: false
	property bool pageFull: false
	property string pop: ""              // which panel hangs from the toolbar
	property real popX: 0
	property string toast: ""
	readonly property bool typing: addrInput.activeFocus
	property var sugg: []
	property int suggIndex: -1

	readonly property int bar: 51
	readonly property int sideW: sidebar && !pageFull ? 264 : 0
	readonly property bool tabBarShown: layout === "separate" && (tabs.length > 1 || store.opt("alwaysTabBar"))
	readonly property bool favBarShown: store.opt("favBar") && layout !== "app"
	readonly property int railW: vertical ? (store.opt("railWide") ? store.opt("railWidth") : 52) : 0
	readonly property int topH: pageFull ? 0 : bar + (tabBarShown ? 36 : 0) + (favBarShown ? 30 : 0)
	readonly property int pinCount: { let n = 0; for (const t of tabs) if (t.pinned) n++; return n }

	function makeTab(o) { return tabComp.createObject(win, { uid: nextUid++, title: o.t || "", url: o.u || "", pinned: !!o.p, used: Date.now() }) }
	function setState(l, c) { busy = true; tabs = l; current = Math.max(0, Math.min(l.length - 1, c)); busy = false; activate(); saveSoon.restart() }
	onCurChanged: if (!busy) activate()
	function ensurePage(t) {
		if (!t || t.page || t.url === "") return
		t.page = pageComp.createObject(pages, { win: win, tab: t })
		t.page.load(t.url)
	}
	// Called whenever a different tab comes to the front.
	function activate() {
		if (cur === shownTab) return
		shownTab = cur
		findOpen = false; pop = ""; menu.open = false; addrInput.focus = false
		if (!cur) return
		ensurePage(cur)
		cur.used = Date.now()
		if (cur.page) { cur.page.view.lifecycleState = WebEngineView.LifecycleState.Active; cur.page.view.forceActiveFocus() }
		else if (!overview) focusAddress()
	}
	// Keep a small picture of the page for the tab overview.
	function snap() {
		const t = cur
		if (!t || !t.page || t.page.view.width < 10 || !t.page.visible) return
		const v = t.page.view
		v.grabToImage(r => { t.grab = r; t.thumb = r.url.toString() }, Qt.size(480, Math.round(480 * v.height / v.width)))
	}
	function select(i) { if (i < 0 || i >= tabs.length || i === current) return; snap(); setState(tabs, i) }
	function newTab(u, o) {
		o = o || {}
		const t = makeTab({ u: u || (o.blank ? "" : startAddress("newTab")) })
		const l = tabs.slice(), at = o.next ? Math.min(l.length, current + 1) : l.length
		l.splice(at, 0, t)
		if (o.background) { setState(l, current); ensurePage(t) } else { snap(); setState(l, at) }
		return t
	}
	function startAddress(kind) { return store.opt(kind) === "home" && store.opt("homepage") !== "" ? store.resolve(store.opt("homepage")) : "" }
	function go(text) {
		const u = store.resolve(text)
		if (u === "" || !cur) return
		addrInput.focus = false; sugg = []
		cur.url = u
		if (cur.page) cur.page.load(u); else ensurePage(cur)
		cur.page.view.forceActiveFocus()
	}
	function closeTab(t) {
		const i = tabs.indexOf(t)
		if (i < 0) return
		if (!priv && appUrl === "") store.addClosed(t.title, t.url)
		const l = tabs.slice(); l.splice(i, 1)
		if (l.length === 0) {
			// The last tab of a Tab Group leaves an empty Start Page; the last tab of a window closes it.
			if (groupId !== "") { setState([makeTab({})], 0); drop(t); return }
			persist(true); drop(t); tabs = []; win.shut(); return
		}
		setState(l, i < current || (i === current && current === l.length) ? current - 1 : current)
		drop(t)
	}
	function drop(t) { if (t.page) { if (pip && pip.page === t.page) pip.end(); t.page.destroy() } t.destroy() }
	function closeOthers(t) { const gone = tabs.filter(x => x !== t && !x.pinned); setState(tabs.filter(x => x === t || x.pinned), 0); setState(tabs, tabs.indexOf(t)); gone.forEach(drop) }
	function reopen() { const c = store.takeClosed(); if (c) newTab(c.u) }
	function moveTab(from, to) {
		// Pinned tabs stay ahead of the others, wherever one is dragged.
		if (tabs[from]) to = tabs[from].pinned ? Math.min(to, pinCount - 1) : Math.max(to, pinCount)
		if (from === to || from < 0 || to < 0 || from >= tabs.length || to >= tabs.length) return
		const l = tabs.slice(), c = cur, t = l.splice(from, 1)[0]
		l.splice(to, 0, t); setState(l, l.indexOf(c))
	}
	function pinTab(t) {
		t.pinned = !t.pinned
		const c = cur, l = tabs.filter(x => x.pinned).concat(tabs.filter(x => !x.pinned))
		setState(l, l.indexOf(c))
	}
	function duplicate(t) { newTab(t.url, { next: true }) }
	function arrange(by) {
		const c = cur, l = tabs.filter(x => x.pinned).concat(tabs.filter(x => !x.pinned).sort((a, b) => by === "title" ? a.title.localeCompare(b.title) : store.host(a.url).localeCompare(store.host(b.url))))
		setState(l, l.indexOf(c))
	}
	function openRequest(request, from) {
		const t = makeTab({ u: "about:blank" })
		t.page = pageComp.createObject(pages, { win: win, tab: t })
		t.page.view.acceptAsNewWindow(request)
		const l = tabs.slice(), at = Math.min(l.length, current + 1)
		l.splice(at, 0, t)
		if (request.destination === WebEngineNewWindowRequest.InNewBackgroundTab) setState(l, current); else { snap(); setState(l, at) }
	}
	function inspect(p) {
		const t = makeTab({ u: "about:blank", t: "Web Inspector" })
		t.page = pageComp.createObject(pages, { win: win, tab: t })
		t.page.view.inspectedView = p.view
		const l = tabs.slice(); l.splice(current + 1, 0, t); snap(); setState(l, current + 1)
	}

	// ---------- what is kept for next time ----------
	function serial() { return tabs.filter(t => t.url !== "" && t.url !== "about:blank").map(t => ({ u: t.url, t: t.title, p: t.pinned })) }
	function persist(closing) {
		if (priv || appUrl !== "") return
		const list = serial()
		if (groupId === "") plainSaved = list; else store.saveGroup(groupId, "", list)
		if (main) store.saveSession({ plain: plainSaved, current: current, group: groupId })
	}
	Timer { id: saveSoon; interval: 1500; onTriggered: win.persist(false) }
	function pageLoaded(p) { saveSoon.restart() }
	function fill(list, at) {
		const old = tabs
		const l = list.map(o => makeTab(o))
		if (l.length === 0) l.push(makeTab({ u: startAddress("newWindow") }))
		setState(l, at || 0)
		old.forEach(drop)
	}
	function switchGroup(id) {
		if (id === groupId) return
		persist(false)
		groupId = id
		fill(id === "" ? plainSaved : (store.group(id) || { tabs: [] }).tabs, 0)
	}
	function newGroup(name, withTabs) {
		const id = "g" + Date.now()
		store.saveGroup(id, name || "Untitled", withTabs ? serial() : [])
		if (withTabs) { groupId = id; persist(false) } else switchGroup(id)
		sidebar = true; sideTab = "groups"
	}
	onShut: persist(true)
	Component.onCompleted: {
		const s = store.session
		if (appUrl !== "") { fill([{ u: appUrl }], 0); return }
		if (main && !priv && store.opt("restore") && s && ((s.plain && s.plain.length > 0) || s.group)) {
			plainSaved = s.plain || []
			groupId = s.group && store.group(s.group) ? s.group : ""
			fill(groupId === "" ? plainSaved : store.group(groupId).tabs, startUrls.length > 0 ? 0 : s.current)
			startUrls.forEach(u => newTab(u))
		} else if (startUrls.length > 0) fill(startUrls.map(u => ({ u: u })), 0)
		else fill([], 0)
	}
	// Tabs left alone for a quarter of an hour give their memory back; they reload when shown again.
	Timer {
		interval: 60000; repeat: true; running: win.store.opt("sleepTabs")
		onTriggered: {
			for (const t of win.tabs) if (t !== win.cur && t.page && !t.audible && !t.loading && !t.page.inPip && Date.now() - t.used > 15 * 60000
				&& t.page.view.lifecycleState === WebEngineView.LifecycleState.Active) t.page.view.lifecycleState = WebEngineView.LifecycleState.Discarded
		}
	}

	// ---------- things the page and the menus ask for ----------
	function copy(text) { Quickshell.clipboardText = text; say("Copied") }
	function say(text) { toast = text; toastOff.restart() }
	Timer { id: toastOff; interval: 2600; onTriggered: win.toast = "" }
	Connections { target: win.store; function onExtensionResult(ok, message) { win.say(message) } }
	function focusAddress() { addrInput.text = cur ? cur.url : ""; addrInput.forceActiveFocus(); addrInput.selectAll(); buildSugg("") }
	function openPop(name, item) {
		if (pop === name) { pop = ""; return }
		popX = item ? item.mapToItem(overlay, item.width / 2, 0).x : width / 2
		pop = name
	}
	function addBookmark() { if (cur && cur.url !== "") { panels.beginMark(cur.title); pop = ""; openPop("bookmark", addr) } }
	function addReading() {
		if (!cur || cur.url === "" || !page) return
		const t = cur
		page.run(Scripts.describe, d => { store.addReading(t.title, t.url, d || ""); say("Added to Reading List") })
	}
	property string pdfFor: ""
	function exportPdf(p, printing) {
		const name = (p.tab.title || "Page").replace(/[\/\\:*?"<>|]/g, " ").trim().substring(0, 80) || "Page"
		pdfFor = printing ? "print" : "save"
		if (printing) { p.view.printToPdf("/tmp/wacos-print-" + Date.now() + ".pdf"); return }
		// A second page with the same title gets "name (2).pdf", as a download does.
		store.run(["sh", "-c", 'f="$1.pdf"; n=2; while [ -e "$f" ]; do f="$1 ($n).pdf"; n=$((n+1)); done; printf %s "$f"', "sh", store.home + "/Downloads/" + name], "", null, (code, out) => { if (code === 0) p.view.printToPdf(out) })
	}
	function pdfDone(path, ok) {
		if (!ok) { say("The page could not be made into a PDF"); return }
		if (pdfFor === "print") { Quickshell.execDetached(["sh", "-c", "if lpstat -d 2>/dev/null | grep -q ': '; then lp \"$1\"; else xdg-open \"$1\"; fi", "sh", path]); say("Sent to the printer, or opened as a PDF when there is none") }
		else say("Saved to Downloads as a PDF")
	}
	function savePage() { if (page) { page.view.triggerWebAction(WebEngineView.SavePage); } }
	function translate() { if (page) { pop = ""; openPop("translate", pageBtn) } }
	function addToDock() {
		if (!cur || !/^https?:/.test(cur.url)) return
		const name = (cur.title || store.host(cur.url)).replace(/[\n\r]/g, " ").substring(0, 40), id = "wacos-webapp-" + store.host(cur.url).replace(/[^a-z0-9]+/gi, "-")
		const dir = store.home + "/.local/share", icon = dir + "/icons/" + id + ".png", url = cur.url
		const write = () => Quickshell.execDetached(["sh", "-c", "mkdir -p \"$1/applications\" && printf '[Desktop Entry]\\nType=Application\\nName=%s\\nExec=wacos-app web --app %s\\nIcon=%s\\nCategories=Network;\\nStartupWMClass=org.wacos.Web\\n' \"$2\" \"$3\" \"$4\" > \"$1/applications/$5.desktop\"", "sh", dir, name, url.replace(/%/g, "%%"), dockIcon.status === Image.Ready ? icon : "wacos-web", id])
		Quickshell.execDetached(["mkdir", "-p", dir + "/icons"])
		if (dockIcon.status === Image.Ready) dockIcon.grabToImage(r => { r.saveToFile(icon); write() }); else write()
		if (Prefs.pinned.indexOf(id) < 0) Prefs.pinned = Prefs.pinned.concat([id])
		say("Added to the Dock as an app")
	}
	Image { id: dockIcon; visible: false; width: 128; height: 128; sourceSize: Qt.size(128, 128); source: win.cur && win.pop === "share" ? win.cur.icon : "" }
	function pageMenu(p, r) {
		const v = p.view, at = v.mapToItem(overlay, r.position.x, r.position.y), l = [], link = r.linkUrl.toString(), media = r.mediaUrl.toString(), text = r.selectedText
		const act = a => () => v.triggerWebAction(a)
		if (link !== "") l.push(["Open Link in New Tab", () => newTab(link, { next: true, background: true })], ["Open Link in New Window", () => wantWindow({ urls: [link] })],
			["Open Link in Private Window", () => wantWindow({ priv: true, urls: [link] })], null,
			["Download Linked File", act(WebEngineView.DownloadLinkToDisk)], ["Add Link to Reading List", () => { store.addReading(r.linkText || link, link, ""); say("Added to Reading List") }],
			["Copy Link", () => copy(link)], null)
		if (r.mediaType === ContextMenuRequest.MediaTypeImage) l.push(["Open Image in New Tab", () => newTab(media, { next: true })], ["Save Image to Downloads", act(WebEngineView.DownloadImageToDisk)],
			["Copy Image", act(WebEngineView.CopyImageToClipboard)], ["Copy Image Address", () => copy(media)], null)
		else if (media !== "") l.push(["Enter Picture in Picture", () => startPip(p), { dim: r.mediaType !== ContextMenuRequest.MediaTypeVideo }], ["Open Media in New Tab", () => newTab(media, { next: true })], ["Download Media", act(WebEngineView.DownloadMediaToDisk)], ["Copy Media Address", () => copy(media)], null)
		if (r.isContentEditable) {
			for (const w of r.spellCheckerSuggestions) l.push([w, () => v.replaceMisspelledWord(w)])
			if (r.spellCheckerSuggestions.length > 0) l.push(null)
			l.push(["Cut", act(WebEngineView.Cut), { dim: text === "" }], ["Copy", act(WebEngineView.Copy), { dim: text === "" }], ["Paste", act(WebEngineView.Paste)], ["Select All", act(WebEngineView.SelectAll)], null)
		} else if (text !== "") {
			const short = text.length > 24 ? text.substring(0, 24) + "…" : text
			l.push(["Copy", act(WebEngineView.Copy)], ["Search with " + store.opt("engine") + " for “" + short + "”", () => newTab(store.search(text), { next: true })], null)
		}
		if (link === "" && media === "" && text === "" && !r.isContentEditable) l.push(["Back", () => v.goBack(), { dim: !v.canGoBack }], ["Forward", () => v.goForward(), { dim: !v.canGoForward }], ["Reload Page", () => v.reload()], null,
			["Show Reader", () => p.toggleReader(), { dim: !p.readerAvailable, check: p.readerOn }], ["Add Page to Reading List", () => addReading()], ["Add Bookmark…", () => addBookmark()], null,
			["Save Page As…", () => savePage()], ["Export as PDF", () => exportPdf(p, false)], ["Print…", () => exportPdf(p, true)], null,
			["Hide Distracting Items…", () => p.startHiding()], ["Translate Page", () => translate()], null,
			["Show Page Source", act(WebEngineView.ViewSource)])
		if (store.opt("develop")) l.push(null, ["Inspect Element", () => inspect(p)])
		menu.show(at.x, at.y, l)
	}
	function tabMenu(t, x, y) {
		menu.show(x, y, [
			["New Tab", () => newTab("", { blank: true })],
			["Duplicate Tab", () => duplicate(t)],
			[t.pinned ? "Unpin Tab" : "Pin Tab", () => pinTab(t)],
			[t.muted ? "Unmute Tab" : "Mute Tab", () => { t.muted = !t.muted }],
			null,
			["Move to New Window", () => { if (tabs.length > 1) { wantWindow({ urls: [t.url] }); closeTab(t) } }, { dim: tabs.length < 2 || t.url === "" }],
			["Move to New Tab Group", () => { const u = t.url, n = t.title; closeTab(t); store.saveGroup("g" + Date.now(), n.substring(0, 24) || "Untitled", [{ u: u, t: n, p: false }]); sidebar = true; sideTab = "groups" }, { dim: t.url === "" }],
		].concat(store.groups.filter(g => g.id !== groupId).map(g => ["Move to “" + g.name + "”", () => { store.saveGroup(g.id, "", g.tabs.concat([{ u: t.url, t: t.title, p: false }])); closeTab(t) }, { dim: t.url === "" }])).concat([
			null,
			["Arrange Tabs by Title", () => arrange("title")],
			["Arrange Tabs by Website", () => arrange("site")],
			null,
			["Close Tab", () => closeTab(t)],
			["Close Other Tabs", () => closeOthers(t), { dim: tabs.length < 2 }]
		]))
	}

	readonly property alias menuLayer: overlay
	function showMenu(x, y, list) { menu.show(x, y, list) }

	// ---------- the address field's list ----------
	function buildSugg(text) {
		const q = text.trim(), lq = q.toLowerCase(), l = [], seen = {}
		suggIndex = -1
		if (q === "") { sugg = []; return }
		const u = store.resolve(q), isSearch = u === store.search(q)
		l.push(isSearch ? { k: "search", t: q, u: u } : { k: "go", t: q, u: u })
		const hit = (t, uu) => (t || "").toLowerCase().indexOf(lq) >= 0 || (uu || "").toLowerCase().indexOf(lq) >= 0
		let n = 0
		for (const t of tabs) if (t !== cur && t.url !== "" && hit(t.title, t.url) && n < 2) { l.push({ k: "tab", t: t.title, u: t.url, tab: t }); n++ }
		n = 0
		for (const b of store.favs.concat(store.marks)) if (hit(b.t, b.u) && !seen[b.u] && n < 3) { seen[b.u] = true; l.push({ k: "mark", t: b.t, u: b.u }); n++ }
		n = 0
		if (!priv) for (const h of store.history) { if (n >= 4) break; if (hit(h.t, h.u) && !seen[h.u]) { seen[h.u] = true; l.push({ k: "hist", t: h.t, u: h.u }); n++ } }
		sugg = l
		if (!priv) store.suggest(q, list => {
			if (addrInput.text.trim() !== q || !typing) return
			const have = sugg.filter(s => s.k !== "more")
			sugg = have.concat(list.filter(s => s !== "" && s.toLowerCase() !== lq).map(s => ({ k: "more", t: s, u: store.search(s) })))
		})
	}
	function pickSugg(s) {
		if (s.k === "tab") { addrInput.focus = false; sugg = []; select(tabs.indexOf(s.tab)); return }
		if (s.k === "search" || s.k === "more") { addrInput.focus = false; sugg = []; cur.url = s.u; if (cur.page) cur.page.load(s.u); else ensurePage(cur); cur.page.view.forceActiveFocus(); return }
		go(s.u)
	}

	// ---------- keys: Safari's, with Ctrl standing for Command ----------
	component Key: Shortcut { context: Qt.WindowShortcut }
	Key { sequence: "Ctrl+T"; enabled: win.appUrl === ""; onActivated: win.newTab("", {}) }
	Key { sequence: "Ctrl+N"; onActivated: win.wantWindow({}) }
	Key { sequence: "Ctrl+Shift+N"; onActivated: win.wantWindow({ priv: true }) }
	Key { sequence: "Ctrl+W"; onActivated: if (win.cur) win.closeTab(win.cur) }
	Key { sequence: "Ctrl+Shift+W"; onActivated: { win.persist(true); win.shut() } }
	Key { sequence: "Ctrl+Shift+T"; onActivated: win.reopen() }
	Key { sequences: ["Ctrl+L", "F6"]; onActivated: win.focusAddress() }
	Key { sequences: ["Ctrl+R", "F5"]; onActivated: if (win.page) win.page.view.reload() }
	Key { sequence: "Ctrl+Shift+R"; onActivated: if (win.page && win.page.readerAvailable) win.page.toggleReader() }
	Key { sequence: "Ctrl+F"; onActivated: if (win.page) { win.findOpen = true; findInput.forceActiveFocus(); findInput.selectAll() } }
	Key { sequence: "Ctrl+G"; onActivated: if (win.page && win.findOpen) win.page.find(findInput.text, false) }
	Key { sequence: "Ctrl+Shift+G"; onActivated: if (win.page && win.findOpen) win.page.find(findInput.text, true) }
	Key { sequence: "Ctrl+D"; onActivated: win.addBookmark() }
	Key { sequence: "Ctrl+Shift+D"; onActivated: win.addReading() }
	Key { sequences: ["Ctrl++", "Ctrl+="]; onActivated: if (win.page) win.page.setZoom(win.page.view.zoomFactor + 0.1) }
	Key { sequence: "Ctrl+-"; onActivated: if (win.page) win.page.setZoom(win.page.view.zoomFactor - 0.1) }
	Key { sequence: "Ctrl+0"; onActivated: if (win.page) win.page.setZoom(win.store.opt("zoom")) }
	Key { sequences: ["Ctrl+[", "Alt+Left"]; onActivated: if (win.page) win.page.view.goBack() }
	Key { sequences: ["Ctrl+]", "Alt+Right"]; onActivated: if (win.page) win.page.view.goForward() }
	Key { sequences: ["Ctrl+Tab", "Ctrl+PgDown"]; onActivated: win.select((win.current + 1) % win.tabs.length) }
	Key { sequences: ["Ctrl+Shift+Tab", "Ctrl+PgUp"]; onActivated: win.select((win.current + win.tabs.length - 1) % win.tabs.length) }
	Key { sequence: "Ctrl+1"; onActivated: win.select(0) }
	Key { sequence: "Ctrl+2"; onActivated: win.select(1) }
	Key { sequence: "Ctrl+3"; onActivated: win.select(2) }
	Key { sequence: "Ctrl+4"; onActivated: win.select(3) }
	Key { sequence: "Ctrl+5"; onActivated: win.select(4) }
	Key { sequence: "Ctrl+6"; onActivated: win.select(5) }
	Key { sequence: "Ctrl+7"; onActivated: win.select(6) }
	Key { sequence: "Ctrl+8"; onActivated: win.select(7) }
	Key { sequence: "Ctrl+9"; onActivated: win.select(win.tabs.length - 1) }
	Key { sequence: "Ctrl+Shift+\\"; enabled: win.appUrl === ""; onActivated: { win.snap(); win.overview = !win.overview } }
	Key { sequence: "Ctrl+Shift+L"; enabled: win.appUrl === ""; onActivated: win.sidebar = !win.sidebar }
	Key { sequence: "Ctrl+Shift+B"; onActivated: win.store.setOpt("favBar", !win.store.opt("favBar")) }
	Key { sequence: "Ctrl+Y"; enabled: win.appUrl === ""; onActivated: { win.sidebar = true; win.sideTab = "history" } }
	Key { sequence: "Ctrl+,"; onActivated: win.settingsOpen = !win.settingsOpen }
	Key { sequence: "Ctrl+P"; onActivated: if (win.page) win.exportPdf(win.page, true) }
	Key { sequence: "Ctrl+S"; onActivated: win.savePage() }
	Key { sequence: "Ctrl+Alt+I"; enabled: win.store.opt("develop"); onActivated: if (win.page) win.inspect(win.page) }
	Key { sequence: "Ctrl+Shift+H"; onActivated: if (win.store.opt("homepage") !== "") win.go(win.store.opt("homepage")) }
	Key {
		sequence: "Escape"
		onActivated: {
			if (menu.open) menu.open = false
			else if (win.pop !== "") win.pop = ""
			else if (win.settingsOpen) win.settingsOpen = false
			else if (win.overview) win.overview = false
			else if (win.typing) { addrInput.focus = false; win.sugg = []; if (win.page) win.page.view.forceActiveFocus() }
			else if (win.findOpen) { win.findOpen = false; if (win.page) { win.page.find("", false); win.page.view.forceActiveFocus() } }
			else if (win.page && win.page.hiding) win.page.stopHiding()
			else if (win.pageFull && win.page) win.page.view.triggerWebAction(WebEngineView.ExitFullScreen)
			else if (win.page && win.cur.loading) win.page.view.stop()
		}
	}

	// a text field of a sheet
	component Field: Rectangle {
		property alias input: fin
		property string hint: ""
		width: parent ? parent.width : 0; height: 32; radius: 16; color: Theme.fill; border { width: fin.activeFocus ? 2 : 0; color: Theme.accent }
		TextInput { id: fin; anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } onAccepted: sheet.done(true) }
		Text { visible: fin.text === ""; x: 14; anchors.verticalCenter: parent.verticalCenter; text: parent.hint; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
	}

	// ---------- a tab, as it shows in the tab bar, the compact toolbar and the side rail ----------
	component TabChip: Rectangle {
		id: chip
		required property var t
		required property int index
		property bool small: false       // icon only
		property bool vert: false
		readonly property bool active: win.cur === t
		property real dragBy: 0
		signal dropped(real by)
		radius: height / 2
		color: active ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(1, 1, 1, 0.95)) : cma.containsMouse ? Theme.fill : win.compact ? Theme.fill : "transparent"
		transform: Translate { x: chip.vert ? 0 : chip.dragBy; y: chip.vert ? chip.dragBy : 0 }
		z: cma.drag.active || dragBy !== 0 ? 10 : 0
		Behavior on color { ColorAnimation { duration: Theme.fast } }
		Item {
			id: face
			anchors.verticalCenter: parent.verticalCenter
			x: chip.small ? (chip.width - 16) / 2 : chip.vert ? 10 : Math.max(10, (chip.width - (16 + 7 + Math.min(name.implicitWidth, chip.width - 64))) / 2)
			width: 16; height: 16
			Image { id: fav; anchors.fill: parent; source: win.store.opt("tabIcons") && chip.t.icon.indexOf("image://favicon/data:") !== 0 ? chip.t.icon : ""; sourceSize: Qt.size(32, 32); visible: status === Image.Ready && !chip.t.loading && !closer.visible; asynchronous: true }
			Ico { anchors.centerIn: parent; visible: !fav.visible && !chip.t.loading && !closer.visible; name: chip.t.url === "" ? "star" : "web"; size: 15; color: Theme.text2 }
			Ico { anchors.centerIn: parent; visible: chip.t.loading && !closer.visible; name: "reload"; size: 14; color: Theme.text2; RotationAnimation on rotation { running: chip.t.loading; from: 0; to: 360; duration: 900; loops: Animation.Infinite } }
		}
		Text {
			id: name
			visible: !chip.small
			anchors.verticalCenter: parent.verticalCenter
			x: face.x + 23; width: Math.min(implicitWidth, chip.width - x - (snd.visible ? 30 : 12))
			elide: Text.ElideRight
			text: chip.t.url === "" ? (win.priv ? "Private Browsing" : "Start Page") : (chip.t.title || win.store.host(chip.t.url) || "Untitled")
			color: Theme.text; opacity: chip.active ? 1 : 0.78
			font { family: Theme.font; pixelSize: 12; weight: chip.active ? Font.Bold : Font.Medium }
		}
		MouseArea {
			id: cma; anchors.fill: parent; hoverEnabled: true
			acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
			property real from: 0
			onPressed: m => { from = chip.vert ? m.y : m.x; if (m.button === Qt.LeftButton) win.select(chip.index) }
			onPositionChanged: m => { if (pressed && pressedButtons & Qt.LeftButton) { const d = (chip.vert ? m.y : m.x) - from; if (Math.abs(d) > 6 || chip.dragBy !== 0) chip.dragBy += d } }
			onReleased: m => { if (chip.dragBy !== 0) { const by = chip.dragBy; chip.dragBy = 0; chip.dropped(by) } }
			onClicked: m => {
				if (m.button === Qt.MiddleButton) win.closeTab(chip.t)
				else if (m.button === Qt.RightButton) { const at = mapToItem(overlay, m.x, m.y); win.tabMenu(chip.t, at.x, at.y) }
			}
		}
		// the close button takes the icon's place while the pointer is over the tab
		Rectangle {
			id: closer
			visible: cma.containsMouse && !chip.t.pinned && !(chip.small && !chip.active) || xma.containsMouse
			x: chip.small ? (chip.width - 18) / 2 : face.x - 1; anchors.verticalCenter: parent.verticalCenter
			width: 18; height: 18; radius: 9; color: xma.containsMouse ? Theme.fillStrong : "transparent"
			Ico { anchors.centerIn: parent; name: "x"; size: 10; stroke: 2.4; color: Theme.text }
			MouseArea { id: xma; anchors { fill: parent; margins: -5 } hoverEnabled: true; onClicked: win.closeTab(chip.t) }
		}
		Ico {
			id: snd
			visible: (chip.t.audible || chip.t.muted) && !chip.small
			anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
			name: chip.t.muted ? "mute" : "vol"; size: 14; color: Theme.accent
			MouseArea { anchors { fill: parent; margins: -4 } onClicked: chip.t.muted = !chip.t.muted }
		}
		Rectangle { visible: chip.small && (chip.t.audible || chip.t.muted); anchors { right: parent.right; top: parent.top; margins: 3 } width: 7; height: 7; radius: 3.5; color: Theme.accent }
	}

	// ---------- sidebar ----------
	WebSidebar {
		id: side
		visible: win.sideW > 0
		width: 264; height: parent.height
		win: win
	}

	// ---------- toolbar ----------
	Item {
		id: tools
		visible: !win.pageFull
		z: 50
		x: win.sideW; width: parent.width - x; height: win.bar
		readonly property real lead: win.sideW > 0 ? 12 : win.lightsWidth + 8
		Row {
			id: leftRow
			x: tools.lead; anchors.verticalCenter: parent.verticalCenter; spacing: 8
			WTool { visible: win.appUrl === ""; icon: "sidebar"; on: false; tip: win.sidebar ? "Hide Sidebar" : "Show Sidebar"; tint: win.sidebar ? Theme.accent : Theme.text; onClicked: win.sidebar = !win.sidebar }
			Rectangle {
				width: 70; height: 34; radius: 17; color: Theme.fill
				Row {
					anchors.centerIn: parent
					WTool { size: 32; plain: true; icon: "back"; tip: "Back"; dim: !win.page || !win.page.view.canGoBack; onClicked: win.page.view.goBack() }
					WTool { size: 32; plain: true; icon: "fwd"; tip: "Forward"; dim: !win.page || !win.page.view.canGoForward; onClicked: win.page.view.goForward() }
				}
			}
			// the profile this window belongs to, once there is more than one
			Rectangle {
				id: profBtn
				visible: win.appUrl === "" && win.store.profiles.length > 0 && tools.room > 420
				width: Math.min(130, profName.implicitWidth + 40); height: 34; radius: 17; color: profMa.containsMouse ? Theme.fillStrong : Theme.fill
				Rectangle { x: 9; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; radius: 8; color: win.store.me.color; Ico { anchors.centerIn: parent; name: "person"; size: 10; stroke: 2; color: "#ffffff" } }
				Text { id: profName; x: 31; width: parent.width - 40; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: win.store.me.name; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
				MouseArea { id: profMa; anchors.fill: parent; hoverEnabled: true; onClicked: win.openPop("profile", profBtn) }
			}
		}
		Row {
			id: rightRow
			anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } spacing: 8
			WTool {
				id: downBtn; visible: win.store.downloads.length > 0; icon: "down"; tip: "Downloads"; tint: win.store.downloading ? Theme.accent : Theme.text
				onClicked: win.openPop("downloads", downBtn)
			}
			WTool { id: extBtn; visible: win.appUrl === "" && !win.priv && win.store.extPaths.length > 0; icon: "puzzle"; tip: "Extensions"; onClicked: win.openPop("ext", extBtn) }
			WTool { id: shareBtn; icon: "share"; tip: "Share"; dim: !win.cur || win.cur.url === ""; onClicked: win.openPop("share", shareBtn) }
			WTool { visible: win.appUrl === ""; icon: "plus"; tip: "New Tab"; onClicked: win.newTab("", {}) }
			WTool { visible: win.appUrl === ""; icon: "tabs"; on: win.overview; tip: "Tab Overview"; onClicked: { win.snap(); win.overview = !win.overview } }
		}
		// the space between the two groups of buttons
		readonly property real from: leftRow.x + leftRow.width + 12
		readonly property real to: rightRow.x - 12
		readonly property real room: Math.max(120, to - from)
		// Compact layout: the tabs share this row, and the tab in front is the address field.
		readonly property real slotGap: 6
		readonly property real otherW: win.tabs.length > 1 ? Math.max(38, Math.min(170, (room - Math.max(260, room * 0.42) - slotGap * (win.tabs.length - 1)) / (win.tabs.length - 1))) : 0
		readonly property real activeW: win.compact ? Math.max(200, room - (win.tabs.length - 1) * (otherW + slotGap)) : Math.min(700, room)
		function slotX(i) { return from + (i <= win.current ? i * (otherW + slotGap) : (i - 1) * (otherW + slotGap) + activeW + slotGap) }
		Repeater {
			model: win.compact ? win.tabs : []
			TabChip {
				required property var modelData
				t: modelData
				visible: !active
				x: tools.slotX(index); y: 9; width: tools.otherW; height: 34
				small: width < 86 || t.pinned
				onDropped: by => win.moveTab(index, Math.max(0, Math.min(win.tabs.length - 1, index + Math.round(by / (tools.otherW + tools.slotGap)))))
			}
		}

		// ----- the address field -----
		Rectangle {
			id: addr
			width: tools.activeW; height: 34; radius: 17
			x: win.compact ? tools.slotX(win.current) : Math.max(tools.from, Math.min(tools.to - width, (win.width - width) / 2 - win.sideW))
			y: 9
			color: win.priv ? (Theme.dark ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0.16, 0.16, 0.18, 0.92)) : win.typing ? (Theme.dark ? Qt.rgba(0, 0, 0, 0.35) : "#ffffff") : Theme.fill
			border { width: win.typing ? 2 : 0; color: Theme.accent }
			readonly property color ink: win.priv ? "#ffffff" : Theme.text
			readonly property color ink2: win.priv ? Qt.rgba(1, 1, 1, 0.6) : Theme.text2
			readonly property string shown: !win.cur || win.cur.url === "" || win.cur.url === "about:blank" ? ""
				: win.store.opt("fullAddress") ? win.cur.url.replace(/^https?:\/\//, "").replace(/\/$/, "") : (win.store.host(win.cur.url) || win.cur.url)
			Behavior on x { enabled: win.compact; NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
			// loading shows as a line along the bottom of the field
			Item {
				anchors.fill: parent; clip: true; visible: !!win.cur && win.cur.loading
				Rectangle { y: parent.height - 2.5; x: 14; height: 2.5; radius: 1.25; width: (parent.width - 28) * Math.max(0.08, (win.cur ? win.cur.progress : 0) / 100); color: Theme.accent; Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } } }
			}
			// page menu on the left
			WTool {
				id: pageBtn; x: 2; y: 2; size: 30; plain: true; glyph: 16
				icon: !win.cur || win.cur.url === "" || win.typing ? "search" : "reader"
				tint: win.page && win.page.readerOn ? Theme.accent : addr.ink2
				onClicked: { if (win.cur && win.cur.url !== "" && !win.typing) win.openPop("page", pageBtn); else win.focusAddress() }
			}
			Row {
				visible: !win.typing && addr.shown !== ""
				anchors.centerIn: parent; spacing: 5
				Ico { visible: !!win.cur && /^https:/.test(win.cur.url); name: "lock"; size: 11; color: addr.ink2; anchors.verticalCenter: parent.verticalCenter }
				Text { visible: !!win.cur && /^http:/.test(win.cur.url); text: "Not Secure —"; color: addr.ink2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Text { text: addr.shown; color: addr.ink; elide: Text.ElideMiddle; width: Math.min(implicitWidth, addr.width - 170); font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			}
			Text {
				visible: !win.typing && addr.shown === ""
				anchors.centerIn: parent; text: win.appUrl !== "" ? "" : "Search or enter website name"; color: addr.ink2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
			}
			MouseArea { anchors { fill: parent; leftMargin: 34; rightMargin: rightBits.width + 6 } cursorShape: Qt.IBeamCursor; enabled: !win.typing && win.appUrl === ""; onClicked: win.focusAddress() }
			TextInput {
				id: addrInput
				anchors { fill: parent; leftMargin: 36; rightMargin: rightBits.width + 10 }
				verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
				opacity: activeFocus ? 1 : 0; enabled: win.appUrl === ""
				color: addr.ink; selectionColor: Theme.accent; selectedTextColor: "#ffffff"
				font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
				inputMethodHints: Qt.ImhUrlCharactersOnly | Qt.ImhNoPredictiveText
				onTextEdited: win.buildSugg(text)
				onAccepted: { if (win.suggIndex >= 0 && win.sugg[win.suggIndex]) win.pickSugg(win.sugg[win.suggIndex]); else win.go(text) }
				onActiveFocusChanged: if (!activeFocus) win.sugg = []
				Keys.onDownPressed: if (win.sugg.length > 0) win.suggIndex = (win.suggIndex + 1) % win.sugg.length
				Keys.onUpPressed: if (win.sugg.length > 0) win.suggIndex = (win.suggIndex + win.sugg.length - 1) % win.sugg.length
			}
			Row {
				id: rightBits
				anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } spacing: 2
				// Adaptive Dark Mode: offer a dark version of a page that only comes light
				Rectangle {
					visible: !win.typing && !!win.page && (win.page.darkOffer || win.page.darkOn) && !win.page.hiding && !win.page.readerOn
					anchors.verticalCenter: parent.verticalCenter
					width: tryText.implicitWidth + 34; height: 24; radius: 12; color: win.page && win.page.darkOn ? Theme.accent : Theme.fillStrong
					Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "moon"; size: 13; color: win.page && win.page.darkOn ? "#ffffff" : addr.ink }
					Text { id: tryText; x: 25; anchors.verticalCenter: parent.verticalCenter; text: win.page && win.page.darkOn ? "Dark" : "Try"; color: win.page && win.page.darkOn ? "#ffffff" : addr.ink; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
					MouseArea { anchors.fill: parent; onClicked: win.page.setDark(!win.page.darkOn, true) }
				}
				Rectangle {
					visible: !!win.page && win.page.hiding
					anchors.verticalCenter: parent.verticalCenter
					width: 52; height: 24; radius: 12; color: Theme.accent
					Text { anchors.centerIn: parent; text: "Done"; color: "#ffffff"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
					MouseArea { anchors.fill: parent; onClicked: win.page.stopHiding() }
				}
				// an extension's page in the Chrome Web Store: add it here
				Rectangle {
					id: addExt
					readonly property string ext: win.cur && !win.priv ? win.store.storeId(win.cur.url) : ""
					visible: !win.typing && ext !== "" && !win.store.hasExtension(ext)
					anchors.verticalCenter: parent.verticalCenter
					width: addExtText.implicitWidth + 20; height: 24; radius: 12; color: Theme.accent
					Text { id: addExtText; anchors.centerIn: parent; text: win.store.extBusy !== "" ? "Adding…" : "Add to Web"; color: "#ffffff"; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
					MouseArea { anchors.fill: parent; onClicked: win.store.addExtension(addExt.ext) }
				}
				WTool {
					visible: !win.typing && !!win.page && (win.page.translated !== "" || win.page.translating)
					size: 30; plain: true; glyph: 15; icon: "translate"; tint: Theme.accent; spin: false; id: trBtn
					onClicked: win.openPop("translate", trBtn)
				}
				WTool {
					id: keyBtn
					visible: !win.typing && !!win.page && !win.priv && (win.page.loginFields || (win.page.formFields && win.store.hasContact))
					size: 30; plain: true; glyph: 15; icon: "key"; tint: win.page && win.store.loginsFor(win.page.host).length > 0 ? Theme.accent : addr.ink2
					onClicked: win.openPop("keys", keyBtn)
				}
				WTool {
					visible: !win.typing && !!win.page && win.page.trackers.length > 0
					size: 30; plain: true; glyph: 15; icon: "shield"; tint: addr.ink2; id: shieldBtn
					onClicked: win.openPop("privacy", shieldBtn)
				}
				WTool {
					visible: !!win.cur && win.cur.url !== "" && !win.typing
					size: 30; plain: true; glyph: 15; tint: addr.ink2
					icon: win.cur && win.cur.loading ? "x" : "reload"
					onClicked: { if (win.cur.loading) win.page.view.stop(); else if (win.page) win.page.view.reload(); else win.ensurePage(win.cur) }
				}
			}
		}
	}

	// ---------- Favourites bar ----------
	Item {
		visible: win.favBarShown && !win.pageFull
		x: win.sideW; y: win.bar + (win.tabBarShown ? 36 : 0) - 4; width: parent.width - x; height: 30
		Row {
			anchors.centerIn: parent; spacing: 4
			Repeater {
				model: win.store.favs.slice(0, Math.max(1, Math.floor((win.width - win.sideW - 40) / 120)))
				Rectangle {
					id: fb
					required property var modelData
					width: Math.min(150, fbt.implicitWidth + 22); height: 24; radius: 12; color: fbm.containsMouse ? Theme.fill : "transparent"
					Text { id: fbt; anchors.centerIn: parent; width: Math.min(implicitWidth, 128); elide: Text.ElideRight; text: fb.modelData.t; color: Theme.text; opacity: 0.85; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					MouseArea { id: fbm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.MiddleButton; onClicked: m => { if (m.button === Qt.MiddleButton || (m.modifiers & Qt.ControlModifier)) win.newTab(fb.modelData.u, { next: true, background: true }); else win.go(fb.modelData.u) } }
				}
			}
		}
	}

	// ---------- tab bar (the Separate layout) ----------
	Item {
		id: tabBar
		visible: win.tabBarShown && !win.pageFull
		x: win.sideW + 12; y: win.bar - 4; width: parent.width - x - 12; height: 34
		readonly property real pinW: 40
		readonly property real each: Math.max(30, (width - win.pinCount * (pinW + 4) - (win.tabs.length - win.pinCount - 1) * 4) / Math.max(1, win.tabs.length - win.pinCount))
		Rectangle { anchors.fill: parent; radius: 17; color: Theme.dark ? Qt.rgba(0, 0, 0, 0.18) : Qt.rgba(0, 0, 0, 0.05) }
		Repeater {
			model: win.layout === "separate" ? win.tabs : []
			TabChip {
				required property var modelData
				t: modelData
				x: index < win.pinCount ? index * (tabBar.pinW + 4) + 3 : win.pinCount * (tabBar.pinW + 4) + (index - win.pinCount) * (tabBar.each + 4) + 3
				y: 3; height: 28
				width: (t.pinned ? tabBar.pinW : tabBar.each) - 6 / Math.max(1, win.tabs.length)
				small: t.pinned || width < 70
				onDropped: by => win.moveTab(index, Math.max(t.pinned ? 0 : win.pinCount, Math.min(t.pinned ? win.pinCount - 1 : win.tabs.length - 1, index + Math.round(by / (width + 4)))))
			}
		}
	}

	// ---------- vertical tabs: icons down the left side, or icons with titles when widened ----------
	Item {
		id: rail
		visible: win.vertical && !win.pageFull
		x: win.sideW; y: win.topH; width: win.railW; height: parent.height - y
		readonly property bool wide: win.store.opt("railWide")
		Flickable {
			anchors { fill: parent; topMargin: 4; bottomMargin: 44 }
			contentHeight: railCol.height; clip: true
			Column {
				id: railCol
				x: 8; width: parent.width - 16; spacing: 4
				Repeater {
					model: win.vertical ? win.tabs : []
					TabChip {
						required property var modelData
						t: modelData
						vert: true
						small: !rail.wide
						width: rail.wide ? railCol.width : 36; height: 36
						onDropped: by => win.moveTab(index, Math.max(0, Math.min(win.tabs.length - 1, index + Math.round(by / 40))))
					}
				}
			}
		}
		WTool { x: 9; anchors { bottom: parent.bottom; bottomMargin: 8 } size: 30; plain: true; glyph: 15; icon: rail.wide ? "back" : "fwd"; tint: Theme.text2; onClicked: win.store.setOpt("railWide", !rail.wide) }
		// drag the edge to make the titles wider or narrower
		MouseArea {
			visible: rail.wide; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 6; cursorShape: Qt.SizeHorCursor
			property real from: 0
			onPressed: m => from = mapToItem(rail.parent, m.x, 0).x - win.store.opt("railWidth")
			onPositionChanged: m => { if (pressed) win.store.setOpt("railWidth", Math.max(140, Math.min(380, Math.round(mapToItem(rail.parent, m.x, 0).x - from)))) }
		}
	}

	// ---------- the page ----------
	Item {
		id: content
		x: win.sideW + win.railW; y: win.topH; width: parent.width - x; height: parent.height - y
		Item { id: pages; anchors.fill: parent }
		// the tab's page is away in the Picture in Picture window
		Rectangle {
			visible: !!win.page && win.page.inPip && !win.overview
			anchors.fill: parent; z: 3; color: Theme.dark ? "#1c1c1e" : "#f2f2f4"
			Column {
				anchors.centerIn: parent; spacing: 14
				Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "pip"; size: 44; stroke: 1.3; color: Theme.text2 }
				Text { anchors.horizontalCenter: parent.horizontalCenter; text: "This video is playing in Picture in Picture"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 } }
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter; width: backText.implicitWidth + 32; height: 32; radius: 16; color: Theme.fill
					Text { id: backText; anchors.centerIn: parent; text: "Bring It Back"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					MouseArea { anchors.fill: parent; onClicked: win.pip.end() }
				}
			}
		}
		Rectangle { visible: !win.pageFull && !!win.page; width: parent.width; height: 1; color: win.sep; z: 3 }
		WebStart { anchors.fill: parent; visible: !!win.cur && win.cur.url === "" && !win.overview; win: win; z: 2 }

		// the page could not be opened
		Rectangle {
			visible: !!win.page && win.page.failed !== "" && !win.page.cert
			anchors.fill: parent; z: 4; color: Theme.dark ? "#1c1c1f" : "#f5f5f7"
			Column {
				anchors.centerIn: parent; spacing: 10; width: Math.min(460, parent.width - 60)
				Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "warn"; size: 44; stroke: 1.4; color: Theme.text2 }
				Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: "Web can’t open the page"; color: Theme.text; font { family: Theme.font; pixelSize: 20; weight: Font.Bold } }
				Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; text: (win.cur ? "“" + win.cur.url + "” " : "") + "could not be opened. " + (win.page ? win.page.failed : ""); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Rectangle {
					anchors.horizontalCenter: parent.horizontalCenter; width: 110; height: 32; radius: 16; color: Theme.accent
					Text { anchors.centerIn: parent; text: "Try Again"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
					MouseArea { anchors.fill: parent; onClicked: win.page.load(win.cur.url) }
				}
			}
		}
		// the site's certificate cannot be trusted
		Rectangle {
			visible: !!win.page && !!win.page.cert
			anchors.fill: parent; z: 5; color: Theme.dark ? "#1c1c1f" : "#f5f5f7"
			Column {
				anchors.centerIn: parent; spacing: 12; width: Math.min(520, parent.width - 60)
				Ico { name: "lock"; size: 40; stroke: 1.4; color: "#ff453a" }
				Text { width: parent.width; wrapMode: Text.Wrap; text: "This Connection Is Not Private"; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.ExtraBold } }
				Text { width: parent.width; wrapMode: Text.Wrap; text: "This website may be pretending to be “" + (win.page && win.page.cert ? win.store.host(win.page.cert.url.toString()) : "") + "” to steal your personal or financial information. You should go back to the previous page.\n\n" + (win.page && win.page.cert ? win.page.cert.description : ""); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Row {
					spacing: 10
					Rectangle {
						width: 100; height: 32; radius: 16; color: Theme.accent
						Text { anchors.centerIn: parent; text: "Go Back"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						MouseArea { anchors.fill: parent; onClicked: { const p = win.page; p.cert.rejectCertificate(); p.cert = null; p.failed = ""; if (p.view.canGoBack) p.view.goBack(); else win.closeTab(win.cur) } }
					}
					Rectangle {
						width: 150; height: 32; radius: 16; color: Theme.fill
						Text { anchors.centerIn: parent; text: "Visit This Website"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						MouseArea { anchors.fill: parent; onClicked: { const p = win.page; p.cert.acceptCertificate(); p.cert = null; p.failed = "" } }
					}
				}
			}
		}
		// the address of the link under the pointer
		Rectangle {
			visible: !!win.page && win.page.hover !== "" && !win.overview
			anchors { left: parent.left; bottom: parent.bottom; margins: 8 } z: 6
			width: Math.min(hoverText.implicitWidth + 20, parent.width * 0.6); height: 24; radius: 12
			color: Theme.dark ? Qt.rgba(0.16, 0.165, 0.19, 0.96) : Qt.rgba(0.97, 0.97, 0.98, 0.96)
			Text { id: hoverText; anchors { fill: parent; leftMargin: 10; rightMargin: 10 } verticalAlignment: Text.AlignVCenter; elide: Text.ElideMiddle; text: win.page ? win.page.hover : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		}
		// find on page
		Rectangle {
			id: findBar
			visible: win.findOpen && !!win.page
			anchors { right: parent.right; top: parent.top; margins: 10 } z: 7
			width: 360; height: 40; radius: 20
			color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.98) : Qt.rgba(0.975, 0.975, 0.985, 0.98)
			Ico { x: 13; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 14; color: Theme.text2 }
			TextInput {
				id: findInput
				anchors { fill: parent; leftMargin: 34; rightMargin: 170 }
				verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
				color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
				onTextEdited: win.page.find(text, false)
				onAccepted: win.page.find(text, false)
				Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Find on Page"; color: Theme.text2; font: parent.font }
			}
			Row {
				anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter } spacing: 2
				Text { anchors.verticalCenter: parent.verticalCenter; rightPadding: 6; text: findInput.text === "" ? "" : win.page && win.page.findCount > 0 ? win.page.findIndex + " of " + win.page.findCount : "Not found"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
				WTool { size: 28; plain: true; glyph: 13; icon: "chevup"; onClicked: win.page.find(findInput.text, true) }
				WTool { size: 28; plain: true; glyph: 13; icon: "chevdown"; onClicked: win.page.find(findInput.text, false) }
				Rectangle {
					width: 50; height: 28; radius: 14; color: Theme.fill; anchors.verticalCenter: parent.verticalCenter
					Text { anchors.centerIn: parent; text: "Done"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					MouseArea { anchors.fill: parent; onClicked: { win.findOpen = false; win.page.find("", false); win.page.view.forceActiveFocus() } }
				}
			}
		}
		// a site asks to use the camera, the location and so on
		Rectangle {
			id: askBar
			readonly property var ask: win.page && win.page.asks.length > 0 ? win.page.asks[0] : null
			function kindOf(t) {
				const T = WebEnginePermission.PermissionType
				return t === T.MediaVideoCapture ? ["camera", "use your camera"] : t === T.MediaAudioCapture ? ["mic", "use your microphone"]
					: t === T.MediaAudioVideoCapture ? ["camera", "use your camera and microphone"] : t === T.Notifications ? ["bell", "send you notifications"]
					: t === T.Geolocation ? ["location", "use your location"] : t === T.DesktopVideoCapture ? ["display", "record your screen"]
					: t === T.DesktopAudioVideoCapture ? ["display", "record your screen and its sound"] : t === T.ClipboardReadWrite ? ["doc", "read what you copied"]
					: t === T.MouseLock ? ["info", "hide and hold the pointer"] : t === T.LocalFontsAccess ? ["doc", "see which fonts are installed"] : ["info", "use a feature of this computer"]
			}
			readonly property var kind: ask ? kindOf(ask.permissionType) : ["info", ""]
			visible: !!ask
			anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 } z: 8
			width: Math.min(parent.width - 20, 520); height: 52; radius: 26
			color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.985) : Qt.rgba(0.975, 0.975, 0.985, 0.985)
			function answer(yes) { const p = win.page, a = ask; if (yes) a.grant(); else a.deny(); p.asks = p.asks.slice(1) }
			Ico { x: 18; anchors.verticalCenter: parent.verticalCenter; name: askBar.kind[0]; size: 18; color: Theme.accent }
			Text { x: 46; width: parent.width - 46 - 190; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; text: askBar.ask ? "“" + win.store.host(askBar.ask.origin.toString()) + "” would like to " + askBar.kind[1] + "." : ""; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Row {
				anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 6
				Rectangle { width: 92; height: 30; radius: 15; color: Theme.fill; Text { anchors.centerIn: parent; text: "Don’t Allow"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } } MouseArea { anchors.fill: parent; onClicked: askBar.answer(false) } }
				Rectangle { width: 70; height: 30; radius: 15; color: Theme.accent; Text { anchors.centerIn: parent; text: "Allow"; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } } MouseArea { anchors.fill: parent; onClicked: askBar.answer(true) } }
			}
		}
		// a name and password were just sent: offer to keep them
		Rectangle {
			id: saveBar
			readonly property var l: win.page ? win.page.pendingLogin : null
			visible: !!l && !askBar.visible
			anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 } z: 8
			width: Math.min(parent.width - 20, 620); height: 52; radius: 26
			color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.985) : Qt.rgba(0.975, 0.975, 0.985, 0.985)
			RectangularShadow { anchors.fill: parent; z: -1; radius: 26; blur: 24; offset: Qt.vector2d(0, 6); color: Qt.rgba(0, 0, 0, Theme.dark ? 0.4 : 0.18) }
			function answer(what) {
				const p = win.page, l = saveBar.l
				p.pendingLogin = null
				if (what === "never") win.store.setNever(l.h, true)
				else if (what === "save") win.store.saveLogin(l.h, l.u, l.p, ok => win.say(ok ? "Password saved in the keyring" : "The system keyring is not available, so the password was not saved"))
			}
			Ico { x: 18; anchors.verticalCenter: parent.verticalCenter; name: "key"; size: 18; color: Theme.accent }
			Text {
				x: 46; width: parent.width - 46 - saveRow.width - 18; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText
				text: saveBar.l ? (saveBar.l.update ? "Update the saved password" : "Save this password") + (saveBar.l.u !== "" ? " for “" + saveBar.l.u + "”" : "") + " on " + saveBar.l.h + "?" : ""
				color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
			}
			Row {
				id: saveRow
				anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 6
				Rectangle { visible: !!saveBar.l && !saveBar.l.update; width: 62; height: 30; radius: 15; color: Theme.fill; Text { anchors.centerIn: parent; text: "Never"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } } MouseArea { anchors.fill: parent; onClicked: saveBar.answer("never") } }
				Rectangle { width: 76; height: 30; radius: 15; color: Theme.fill; Text { anchors.centerIn: parent; text: "Not Now"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } } MouseArea { anchors.fill: parent; onClicked: saveBar.answer("no") } }
				Rectangle { width: saveBar.l && saveBar.l.update ? 74 : 62; height: 30; radius: 15; color: Theme.accent; Text { anchors.centerIn: parent; text: saveBar.l && saveBar.l.update ? "Update" : "Save"; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.Bold } } MouseArea { anchors.fill: parent; onClicked: saveBar.answer("save") } }
			}
		}
		WebOverview { anchors.fill: parent; z: 20; win: win }
	}

	// ---------- things that float over the window ----------
	Item {
		id: overlay
		anchors.fill: parent
		z: 200

		// the list under the address field
		Rectangle {
			id: suggBox
			visible: win.typing && win.sugg.length > 0
			x: tools.x + addr.x - (width - addr.width) / 2; y: win.bar - 4
			width: Math.max(addr.width, Math.min(560, win.width - 40)); height: suggCol.height + 12; radius: 18
			color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.985) : Qt.rgba(0.975, 0.975, 0.985, 0.985)
			RectangularShadow { anchors.fill: parent; z: -1; radius: 18; blur: 30; offset: Qt.vector2d(0, 8); color: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.2) }
			Column {
				id: suggCol
				x: 6; y: 6; width: parent.width - 12
				Repeater {
					model: win.sugg
					Rectangle {
						id: sr
						required property var modelData
						required property int index
						readonly property bool lit: win.suggIndex === index || sma.containsMouse
						width: suggCol.width; height: 32; radius: 10; color: lit ? Theme.accent : "transparent"
						Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; size: 15; color: sr.lit ? "#ffffff" : Theme.text2; name: ({ search: "search", more: "search", go: "web", tab: "tabs", mark: "book", hist: "clock" })[sr.modelData.k] }
						Text {
							x: 36; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; textFormat: Text.PlainText
							text: sr.modelData.k === "search" || sr.modelData.k === "more" || sr.modelData.k === "go" ? sr.modelData.t : (sr.modelData.t || win.store.host(sr.modelData.u)) + "  —  " + (sr.modelData.k === "tab" ? "Switch to Tab" : sr.modelData.u.replace(/^https?:\/\//, ""))
							color: sr.lit ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
						}
						MouseArea { id: sma; anchors.fill: parent; hoverEnabled: true; onPressed: win.pickSugg(sr.modelData) }
					}
				}
			}
		}

		WebPanels { id: panels; win: win }

		WMenu { id: menu }

		// a script's message, or a sign-in the site asks for
		Rectangle {
			id: sheet
			readonly property var d: win.page ? win.page.dialog : null
			readonly property var r: d ? d.request : null
			readonly property bool auth: !!d && d.kind === "auth"
			readonly property bool prompt: !!d && d.kind === "script" && r.type === JavaScriptDialogRequest.DialogTypePrompt
			visible: !!d
			anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.28)
			function done(ok) {
				const p = win.page
				if (auth) { if (ok) r.dialogAccept(userF.input.text, passF.input.text); else r.dialogReject() }
				else if (ok) r.dialogAccept(promptF.input.text); else r.dialogReject()
				p.dialog = null; userF.input.text = ""; passF.input.text = ""; promptF.input.text = ""
			}
			onVisibleChanged: if (visible) { promptF.input.text = prompt ? r.defaultText : ""; (auth ? userF.input : prompt ? promptF.input : sheet).forceActiveFocus() }
			Keys.onReturnPressed: done(true)
			Keys.onEscapePressed: done(false)
			MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }
			Rectangle {
				anchors.centerIn: parent; width: 380; height: sheetCol.height + 40; radius: 22
				color: Theme.dark ? Qt.rgba(0.165, 0.17, 0.195, 0.99) : Qt.rgba(0.975, 0.975, 0.985, 0.99)
				Column {
					id: sheetCol
					x: 20; y: 20; width: parent.width - 40; spacing: 10
					Text { width: parent.width; wrapMode: Text.Wrap; text: sheet.auth ? "Sign in to " + (sheet.r ? win.store.host(sheet.r.url.toString()) || sheet.r.proxyHost : "") : win.cur ? win.store.host(win.cur.url) : ""; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
					Text { width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 12; elide: Text.ElideRight; textFormat: Text.PlainText; text: sheet.auth ? (sheet.r && sheet.r.realm ? "“" + sheet.r.realm + "” asks for a name and password." : "This site asks for a name and password.") : sheet.r ? sheet.r.message : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					Field { id: userF; visible: sheet.auth; hint: "Name"; input.KeyNavigation.tab: passF.input }
					Field { id: passF; visible: sheet.auth; hint: "Password"; input.echoMode: TextInput.Password }
					Field { id: promptF; visible: sheet.prompt }
					Row {
						anchors.right: parent.right; spacing: 8
						Rectangle {
							visible: sheet.auth || (sheet.r && sheet.r.type !== JavaScriptDialogRequest.DialogTypeAlert)
							width: 84; height: 30; radius: 15; color: Theme.fill
							Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
							MouseArea { anchors.fill: parent; onClicked: sheet.done(false) }
						}
						Rectangle {
							width: 84; height: 30; radius: 15; color: Theme.accent
							Text { anchors.centerIn: parent; text: sheet.auth ? "Sign In" : sheet.r && sheet.r.type === JavaScriptDialogRequest.DialogTypeBeforeUnload ? "Leave" : "OK"; color: "#ffffff"; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
							MouseArea { anchors.fill: parent; onClicked: sheet.done(true) }
						}
					}
				}
			}
		}

		WebSettings { win: win }

		// a short message at the bottom of the window
		Rectangle {
			anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: win.toast !== "" ? 22 : 6 }
			opacity: win.toast !== "" ? 1 : 0; visible: opacity > 0
			width: toastText.implicitWidth + 32; height: 34; radius: 17
			color: Theme.dark ? Qt.rgba(0.2, 0.205, 0.23, 0.97) : Qt.rgba(0.15, 0.15, 0.17, 0.92)
			Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
			Behavior on anchors.bottomMargin { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
			Text { id: toastText; anchors.centerIn: parent; text: win.toast; color: "#ffffff"; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
		}
	}
}
