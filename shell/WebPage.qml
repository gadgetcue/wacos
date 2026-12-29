import QtQuick
import QtWebEngine
import "lib/WebScripts.js" as Scripts

// One tab's page: the engine view and what the window needs to know about it.
Item {
	id: page
	required property var win      // the WebWindow
	required property var tab      // the tab's record (title, address, icon ...)
	readonly property var store: win.store
	anchors.fill: parent
	visible: win.cur === tab && !win.overview
	readonly property alias view: view
	readonly property string host: store.host(view.url.toString())

	property bool readerAvailable: false
	property bool readerOn: false
	property bool darkOffer: false     // the page is light and a dark version can be tried
	property bool darkOn: false
	property bool hiding: false        // choosing items to hide
	property int findCount: 0
	property int findIndex: 0
	property var trackers: []          // trackers stopped on this page
	property string failed: ""         // why the page could not be opened
	property var cert: null            // a certificate error waiting for an answer
	property var asks: []              // permission requests waiting for an answer
	property var dialog: null          // a script or sign-in dialog waiting for an answer
	property string hover: ""          // address of the link under the pointer
	property bool loginFields: false   // the page has a sign-in form
	property bool loginFresh: false    // ... one that asks for a new password
	property bool formFields: false    // the page has a form contact details fit in
	property var pendingLogin: null    // a name and password just sent, waiting to be saved: { h, u, p, update }
	property string translated: ""     // language the page is shown in, "" for its own
	property bool translating: false
	property bool hasVideo: false
	property bool inPip: false         // the page is playing in the Picture in Picture window

	function load(u) { failed = ""; view.url = u }
	function run(js, done) { if (done) view.runJavaScript(js, done); else view.runJavaScript(js) }
	// The same, apart from the page's own scripts, which cannot see or change what runs here.
	function runApart(js, done) { if (done) view.runJavaScript(js, WebEngineScript.ApplicationWorld, done); else view.runJavaScript(js, WebEngineScript.ApplicationWorld) }

	// ----- passwords -----
	function watchLogin() {
		loginFields = false; loginFresh = false; formFields = false
		if (!/^https?:/.test(view.url.toString())) return
		runApart(Scripts.loginWatch, r => { if (r) { loginFields = !!r.fields; loginFresh = !!r.fresh; formFields = !!r.form } })
	}
	function gotLogin(l) {
		if (win.priv || !store.opt("passwords") || !l || typeof l.p !== "string" || l.p === "" || l.p.length > 200 || store.neverSave.indexOf(host) >= 0) return
		const h = host, u = String(l.u || "").substring(0, 200)
		if (!store.logins.some(x => x.h === h && x.u === u)) { pendingLogin = { h: h, u: u, p: l.p, update: false }; return }
		store.password(h, u, old => { if (old !== l.p) pendingLogin = { h: h, u: u, p: l.p, update: true } })
	}
	function fillLogin(u) { store.password(host, u, p => { if (p === null) win.say("The keyring did not give the password"); else runApart(Scripts.loginFill(u, p)) }) }
	function fillStrong() { const p = store.strongPassword(); runApart(Scripts.strongFill(p), n => win.say(n > 0 ? "Strong password filled in. Web offers to save it when you sign up." : "No password field found")) }
	function fillContact() { runApart(Scripts.contactFill(store.contact), n => win.say(n > 0 ? "Filled in " + n + (n === 1 ? " field" : " fields") : "No matching fields on this page")) }

	// ----- translation -----
	property int trRun: 0
	function translate(to) {
		const mine = ++trRun
		translating = true
		runApart(Scripts.trCollect, r => {
			if (mine !== trRun) return
			if (!r || !r.texts || r.texts.length === 0) { translating = false; win.say("There is no text to translate on this page"); return }
			// pieces go out in groups, each small enough for one request
			const groups = []
			let at = 0
			while (at < r.texts.length) {
				let n = 0, chars = 0
				while (at + n < r.texts.length && n < 60 && chars + r.texts[at + n].length < 3500) { chars += r.texts[at + n].length; n++ }
				if (n === 0) n = 1
				groups.push([at, r.texts.slice(at, at + n).map(t => t.substring(0, 3500))]); at += n
			}
			let i = 0
			const next = () => {
				if (mine !== trRun) return
				if (i >= groups.length) { translating = false; translated = to; return }
				const g = groups[i++]
				store.translateTexts(g[1], to, (out, why) => {
					if (mine !== trRun) return
					if (!out) { translating = false; if (i > 1) translated = to; win.say(why); return }
					runApart(Scripts.trApply(g[0], out)); translated = to; next()
				})
			}
			if (r.title) store.translateTexts([r.title], to, out => { if (out && mine === trRun) runApart(Scripts.trTitle(out[0])) })
			next()
		})
	}
	function showOriginal() { trRun++; translating = false; translated = ""; runApart(Scripts.trRestore) }
	function toggleReader() {
		if (readerOn) { run(Scripts.readerHide); readerOn = false; return }
		run(Scripts.readerShow(readerLook()), ok => { readerOn = !!ok })
	}
	// Reader's paper follows the system until one is chosen.
	function readerLook() { const t = store.opt("readerTheme"); return { theme: t === "auto" ? (Theme.dark ? "night" : "white") : t, font: store.opt("readerFont"), size: store.opt("readerSize") } }
	function restyleReader() { if (readerOn) run(Scripts.readerStyle(readerLook())) }
	function setDark(on, keep) {
		run(on ? Scripts.darkApply : Scripts.darkRemove); darkOn = on; darkOffer = !on
		if (keep && !win.priv) store.setSite(host, "dark", on ? true : undefined)
	}
	function startHiding() { hiding = true; run(Scripts.hideStart) }
	function stopHiding() { hiding = false; run(Scripts.hideStop) }
	function showHidden() { store.setSite(host, "hidden", undefined); view.reload() }
	function setZoom(z) {
		z = Math.max(0.5, Math.min(3, Math.round(z * 100) / 100))
		view.zoomFactor = z
		if (!win.priv) store.setSite(host, "zoom", Math.abs(z - store.opt("zoom")) < 0.01 ? undefined : z)
	}
	function find(text, back) { view.findText(text, back ? WebEngineView.FindBackward : 0) }
	// What is decided once a page has arrived: zoom, hidden items, Reader, the dark version.
	function settle() {
		const s = store.site(host)
		view.zoomFactor = s.zoom || store.opt("zoom")
		if (s.hidden && s.hidden.length > 0) run(Scripts.hideApply(s.hidden))
		readerOn = false
		translated = ""; translating = false; trRun++
		watchLogin()
		run(Scripts.pipFind, v => { hasVideo = !!v })
		run(Scripts.readerCheck, ok => { readerAvailable = !!ok })
		const mode = store.opt("dark")
		darkOn = false; darkOffer = false
		if (Theme.dark && mode !== "off") run(Scripts.darkCheck, light => {
			if (!light) return
			if (mode === "always" || s.dark) setDark(true, false); else darkOffer = true
		})
	}

	Connections {
		target: page.store
		function onTrackerBlocked(tracker, at) { if (at === view.url.toString().replace(/^[a-z]+:\/\/(?:[^@\/]*@)?([^\/:?#]+).*/i, "$1") && page.trackers.indexOf(tracker) < 0) page.trackers = page.trackers.concat([tracker]) }
	}

	WebEngineView {
		id: view
		anchors.fill: parent
		profile: page.win.priv ? page.store.secret : page.store.normal
		backgroundColor: "#ffffff"
		audioMuted: page.tab.muted
		settings.javascriptEnabled: page.store.opt("javascript")
		settings.javascriptCanOpenWindows: !page.store.opt("popups")
		settings.playbackRequiresUserGesture: !page.store.opt("autoplay")
		settings.fullScreenSupportEnabled: true
		settings.pdfViewerEnabled: true
		settings.pluginsEnabled: true
		settings.scrollAnimatorEnabled: true
		settings.focusOnNavigationEnabled: false
		settings.dnsPrefetchEnabled: true
		settings.errorPageEnabled: false
		settings.unknownUrlSchemePolicy: WebEngineSettings.AllowUnknownUrlSchemesFromUserInteraction
		settings.forceDarkMode: false

		onTitleChanged: page.tab.title = title
		onUrlChanged: { page.tab.url = url.toString(); page.trackers = [] }
		onIconChanged: { page.tab.icon = icon.toString(); if (!page.win.priv) page.store.noteIcon(url.toString(), icon.toString()) }
		onRecentlyAudibleChanged: page.tab.audible = recentlyAudible
		onLoadingChanged: info => {
			page.tab.loading = info.status === WebEngineView.LoadStartedStatus
			if (info.status === WebEngineView.LoadStartedStatus) { page.failed = ""; page.readerAvailable = false; page.hiding = false; return }
			if (info.status === WebEngineView.LoadSucceededStatus) {
				page.settle()
				if (!page.win.priv) page.store.visit(url.toString(), title)
				page.win.pageLoaded(page)
			} else if (info.status === WebEngineView.LoadFailedStatus && info.errorCode !== -3 && info.isErrorPage !== true) {
				// A site with no secure version: go back to the plain address once.
				const u = info.url.toString()
				if (page.store.opt("httpsFirst") && /^https:/.test(u) && info.errorDomain === WebEngineLoadingInfo.ConnectionErrorDomain) { page.store.allowInsecure(page.store.host(u)); page.store.allowInsecure("www." + page.store.host(u)) }
				page.failed = info.errorString || "The page could not be opened."
			}
		}
		onLoadProgressChanged: page.tab.progress = loadProgress
		onLinkHovered: u => page.hover = u.toString()
		onFindTextFinished: r => { page.findCount = r.numberOfMatches; page.findIndex = r.activeMatch }
		onJavaScriptConsoleMessage: (level, message) => {
			if (!message.startsWith("__wacos__")) return
			let m = null
			try { m = JSON.parse(message.substring(9)) } catch (e) { return }
			if (m.hide && !page.win.priv) page.store.setSite(page.host, "hidden", (page.store.site(page.host).hidden || []).concat([m.hide]))
			if (m.hideDone) page.hiding = false
			if (m.login) page.gotLogin(m.login)
			if (m.loginFocus) { page.loginFields = true; page.loginFresh = !!m.loginFocus.fresh; if (m.loginFocus.empty) page.win.loginFocused(page) }
		}
		onNewWindowRequested: request => page.win.openRequest(request, page)
		onWindowCloseRequested: page.win.closeTab(page.tab)
		onFullScreenRequested: request => { request.accept(); if (!page.inPip) page.win.pageFull = request.toggleOn }
		onContextMenuRequested: request => { request.accepted = true; page.win.pageMenu(page, request) }
		onCertificateError: error => { error.defer(); page.cert = error }
		onPermissionRequested: permission => { page.asks = page.asks.concat([permission]) }
		onJavaScriptDialogRequested: request => { request.accepted = true; page.dialog = { kind: "script", request: request } }
		onAuthenticationDialogRequested: request => { request.accepted = true; page.dialog = { kind: "auth", request: request } }
		onRenderProcessTerminated: (status, code) => { page.failed = "This page stopped working and was closed. Reload to open it again." }
		onPrintRequested: page.win.exportPdf(page, true)
		onPdfPrintingFinished: (path, ok) => page.win.pdfDone(path, ok)
	}
}
