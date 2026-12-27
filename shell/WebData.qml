import QtQuick
import Quickshell
import QtWebEngine
import WacosWeb

// Everything the windows of the Web app share: settings, bookmarks, the Reading List, history,
// Tab Groups, downloads, the privacy count, and the two engine profiles (normal and private).
Item {
	id: data
	visible: false
	readonly property string home: Quickshell.env("HOME")

	// A profile keeps its own bookmarks, history, tabs, website store, passwords and extensions.
	// pid is "" for the first profile; the others name the first one as their base and share its settings.
	property string pid: ""
	property var base: null
	readonly property var root: base || data
	readonly property string tail: pid === "" ? "" : "-" + pid
	AppStore { id: db; name: "web" + data.tail }
	AppStore { id: hist; name: "web-history" + data.tail }   // items: [{ u, t, at }] newest first
	WebRun { id: runner }
	function run(command, input, env, done) { runner.run(command, input, env, done) }

	// Nothing is read or changed before both saved files have arrived.
	readonly property bool ready: db.ready && hist.ready
	// Bookmarks, the Reading List and Tab Groups travel with sync, so the time each was last changed is kept.
	readonly property var synced: ["favs", "marks", "folders", "reading", "groups"]
	function remember(key, value, at) {
		const e = Object.assign({}, db.extra); e[key] = value
		if (synced.indexOf(key) >= 0) { const m = Object.assign({}, e.mods || {}); m[key] = at || Date.now(); e.mods = m; if (!at) sync.soon() }
		db.extra = e
	}
	readonly property var extra: db.extra
	function wipe() { db.extra = ({}); hist.items = []; shield.clearCookies(); normal.clearHttpCache() }

	// ---------- settings ----------
	readonly property var defaults: ({
		layout: "separate",         // separate, compact or vertical
		railWide: false, railWidth: 220,
		alwaysTabBar: false, tabIcons: true, favBar: false,
		homepage: "", newWindow: "start", newTab: "start", restore: true,
		engine: "DuckDuckGo", suggest: true,
		trackers: true, gpc: true, popups: true, httpsFirst: false, cookies: "keep",
		dark: "ask",                // Adaptive Dark Mode: off, ask or always
		zoom: 1.0, autoplay: true, fullAddress: false, develop: false, javascript: true,
		sleepTabs: true, keepHistory: "year",
		readerTheme: "auto", readerFont: "sans", readerSize: 19,
		profileName: "Personal", profileColor: "#3b8dff",
		passwords: true, contactName: "", contactEmail: "", contactPhone: "", contactStreet: "", contactCity: "", contactPostcode: "", contactCountry: "",
		trEngine: "google", trUrl: "", trKey: "", trLang: "",
		syncMode: "off", syncFolder: "", syncUrl: "", syncUser: "", syncDevice: "",
		startFavs: true, startFrequent: true, startPrivacy: true, startReading: true, startClosed: true, startBg: "none"
	})
	readonly property var ownSettings: db.extra.settings || ({})
	readonly property var settings: root.ownSettings
	function opt(k) { return settings[k] !== undefined ? settings[k] : defaults[k] }
	function setOpt(k, v) { if (base) { base.setOpt(k, v); return } const s = Object.assign({}, ownSettings); s[k] = v; remember("settings", s) }

	// ---------- profiles ----------
	readonly property var ownProfiles: db.extra.profiles || []       // [{ id, name, color }], kept by the first profile
	readonly property var profiles: root.ownProfiles
	readonly property var me: pid === "" ? ({ id: "", name: opt("profileName"), color: opt("profileColor") }) : (profiles.find(p => p.id === pid) || ({ id: pid, name: "Profile", color: "#8e8e93" }))
	readonly property var everyProfile: [{ id: "", name: opt("profileName"), color: opt("profileColor") }].concat(profiles)
	readonly property var profileColors: ["#3b8dff", "#34c759", "#ff9f0a", "#ff453a", "#bf5af2", "#ff375f", "#64d2ff", "#8e8e93"]
	function addProfile(name) {
		const id = "p" + Date.now().toString(36)
		root.remember("profiles", profiles.concat([{ id: id, name: name.trim() || "Profile", color: profileColors[(profiles.length + 1) % profileColors.length] }]))
		return id
	}
	function editProfile(id, key, value) {
		if (id === "") { setOpt(key === "name" ? "profileName" : "profileColor", value); return }
		root.remember("profiles", profiles.map(p => p.id === id ? Object.assign({}, p, { [key]: value }) : p))
	}
	signal profileRemoved(string id)
	function removeProfile(id) { if (id === "") return; root.profileRemoved(id); root.remember("profiles", profiles.filter(p => p.id !== id)) }
	// A deleted profile's files are still open while Web runs, so they are removed at the next start.
	function leftovers() {
		const share = Quickshell.env("XDG_DATA_HOME") || home + "/.local/share"
		return [share + "/wacos/web" + tail + ".json", share + "/wacos/web-history" + tail + ".json", extFolder, normal ? normal.persistentStoragePath : "", normal ? normal.cachePath : ""]
	}
	function removeLeftovers() {
		const gone = extra.gone || []
		if (gone.length === 0) return
		// only paths that carry a profile's own id are ever removed
		const paths = gone.filter(g => g.id && !profiles.some(p => p.id === g.id)).reduce((all, g) => all.concat(g.paths.filter(p => p.indexOf("-" + g.id) >= 0)), [])
		if (paths.length > 0) Quickshell.execDetached(["rm", "-rf", "--"].concat(paths))
		remember("gone", [])
	}

	// ---------- passwords: the list of sites and names is kept here, the passwords themselves in the system keyring ----------
	readonly property var logins: db.extra.logins || []          // [{ h, u }]
	readonly property var neverSave: db.extra.neverSave || []    // sites never to offer saving for
	readonly property string keyProfile: pid === "" ? "main" : pid
	property int keyringState: 0                                  // 0 not asked yet, 1 there, -1 missing
	function checkKeyring(done) { run(["wacos-keyring", "check"], "", null, code => { root.keyringState = code === 0 ? 1 : -1; if (done) done(code === 0) }) }
	function loginsFor(h) { return logins.filter(l => l.h === h) }
	function password(h, u, done) { run(["wacos-keyring", "get", keyProfile, h, u], "", null, (code, out) => done(code === 0 ? out.replace(/\n$/, "") : null)) }
	function saveLogin(h, u, p, done) {
		run(["wacos-keyring", "store", keyProfile, h, u], p, null, (code, out, err) => {
			if (code === 0) root.keyringState = 1
			if (code === 0) remember("logins", logins.filter(l => !(l.h === h && l.u === u)).concat([{ h: h, u: u }]).sort((a, b) => a.h.localeCompare(b.h)))
			else root.keyringState = -1
			if (done) done(code === 0)
		})
	}
	function removeLogin(h, u) { run(["wacos-keyring", "delete", keyProfile, h, u], "", null, null); remember("logins", logins.filter(l => !(l.h === h && l.u === u))) }
	function setNever(h, on) { remember("neverSave", on ? neverSave.filter(x => x !== h).concat([h]) : neverSave.filter(x => x !== h)) }
	function strongPassword() {
		const a = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		let s = ""
		for (let i = 0; i < 18; i++) s += (i === 6 || i === 12 ? "-" : "") + a.charAt(Math.floor(Math.random() * a.length))
		return s
	}
	readonly property var contact: ({ name: opt("contactName"), email: opt("contactEmail"), phone: opt("contactPhone"), street: opt("contactStreet"), city: opt("contactCity"), postcode: opt("contactPostcode"), country: opt("contactCountry") })
	readonly property bool hasContact: opt("contactName") !== "" || opt("contactEmail") !== ""

	// ---------- extensions (Chrome's kind), one set per profile ----------
	readonly property var extManager: normalProfile ? normalProfile.extensionManager : null
	property int extTick: 0
	// The engine carries a few parts of its own built the same way (its PDF viewer, for one); those are not listed.
	readonly property var extensions: { extTick; extPaths; const l = extManager ? extManager.extensions : [], out = []; for (let i = 0; i < l.length; i++) if (extPaths.indexOf(l[i].path) >= 0) out.push(l[i]); return out }
	readonly property string extFolder: home + "/.local/share/wacos/web-extensions" + tail
	property string extBusy: ""
	signal extensionResult(bool ok, string message)
	Connections {
		target: data.extManager
		function onLoadFinished(e) {
			// the engine loads an extension switched off; the ones in Web's list are meant to run
			// (not from inside this signal: the engine crashes when asked there)
			if (e.error === "") extOn.restart()
			data.extTick++
			if (data.extBusy === "") return
			data.extBusy = ""
			if (e.error !== "") { data.extensionResult(false, e.error); return }
			if (data.extPaths.indexOf(e.path) < 0) data.remember("extPaths", data.extPaths.concat([e.path]))
			data.extensionResult(true, "“" + e.name + "” was added")
		}
		function onUnloadFinished(e) { data.extTick++ }
		function onUninstallFinished(e) { data.extTick++ }
	}
	Timer {
		id: extOn; interval: 300
		onTriggered: {
			const l = data.extensions
			for (let i = 0; i < l.length; i++) if (l[i].error === "" && !l[i].isEnabled && data.extOff.indexOf(l[i].path) < 0) shield.setExtensionOn(l[i].path, true)
			data.extTick++
		}
	}
	function addExtension(source) {
		if (source.trim() === "" || extBusy !== "") return
		extBusy = source
		run(["wacos-webext", source.trim().replace(/^~/, home), extFolder], "", null, (code, out, err) => {
			if (code !== 0) { extBusy = ""; extensionResult(false, err || "The extension could not be added."); return }
			extManager.loadExtension(out.trim())
		})
	}
	// Web keeps the list of added extensions itself and hands them to the engine each time it starts.
	readonly property var extPaths: db.extra.extPaths || []
	readonly property var extOff: db.extra.extOff || []           // folders of extensions that are switched off
	property bool extLoaded: false
	function loadExtensions() { if (extLoaded || !extManager) return; extLoaded = true; for (const p of extPaths) if (extOff.indexOf(p) < 0) extManager.loadExtension(p) }
	function removeExtension(path) {
		shield.unloadExtension(path)
		remember("extPaths", extPaths.filter(p => p !== path)); remember("extOff", extOff.filter(p => p !== path))
		if (path.indexOf(extFolder + "/") === 0) Quickshell.execDetached(["rm", "-rf", "--", path])
		extTick++
	}
	function enableExtension(path, on) {
		if (on) { remember("extOff", extOff.filter(p => p !== path)); extManager.loadExtension(path) }
		else { remember("extOff", extOff.concat([path])); shield.unloadExtension(path) }
		extTick++
	}
	// what the Settings list shows: every added extension, loaded or switched off
	readonly property var extList: { extTick; return extPaths.map(p => { const e = extensions.find(x => x.path === p); return { path: p, on: extOff.indexOf(p) < 0, name: e ? e.name : p.replace(/.*\//, ""), description: e ? e.description : "Switched off", error: e ? e.error : "", popup: e ? e.actionPopupUrl.toString() : "" } }) }
	function storeId(u) { const m = /^https:\/\/(?:chromewebstore\.google\.com|chrome\.google\.com\/webstore)\/detail\/(?:[^\/]+\/)?([a-p]{32})/.exec(u || ""); return m ? m[1] : "" }
	function hasExtension(id) { return extPaths.some(p => p.indexOf("/" + id) >= 0) }

	// ---------- translation ----------
	readonly property var languages: [["en", "English"], ["hi", "Hindi"], ["mr", "Marathi"], ["es", "Spanish"], ["fr", "French"], ["de", "German"], ["it", "Italian"], ["pt", "Portuguese"], ["nl", "Dutch"],
		["ru", "Russian"], ["uk", "Ukrainian"], ["pl", "Polish"], ["tr", "Turkish"], ["ar", "Arabic"], ["bn", "Bengali"], ["ur", "Urdu"], ["gu", "Gujarati"], ["ta", "Tamil"], ["te", "Telugu"],
		["zh-CN", "Chinese (Simplified)"], ["zh-TW", "Chinese (Traditional)"], ["ja", "Japanese"], ["ko", "Korean"], ["id", "Indonesian"], ["vi", "Vietnamese"], ["th", "Thai"]]
	readonly property string myLanguage: { const want = opt("trLang") || Qt.locale().name.substring(0, 2); return languages.some(l => l[0] === want) ? want : "en" }
	function languageName(code) { const l = languages.find(x => x[0] === code); return l ? l[1] : code }
	readonly property string trService: opt("trEngine") === "libre" ? (host(opt("trUrl")) || "your LibreTranslate server") : "Google Translate"
	// Translate a list of short texts; done(list or null, why it failed).
	function translateTexts(list, to, done) {
		const x = new XMLHttpRequest(), libre = opt("trEngine") === "libre"
		x.onreadystatechange = () => {
			if (x.readyState !== 4) return
			if (x.status !== 200) { done(null, x.status === 0 ? "The translation service could not be reached." : "The translation service answered " + x.status + "."); return }
			try {
				const r = JSON.parse(x.responseText)
				let out
				if (libre) out = Array.isArray(r.translatedText) ? r.translatedText : [r.translatedText]
				else out = list.length === 1 && !Array.isArray(r[0]) ? [r[0]] : r.map(e => Array.isArray(e) ? e[0] : e)
				done(out.length === list.length ? out : null, "The translation service gave an answer Web could not read.")
			} catch (e) { done(null, "The translation service gave an answer Web could not read.") }
		}
		if (libre) {
			if (opt("trUrl") === "") { done(null, "Enter the address of a LibreTranslate server in Web Settings first."); return }
			x.open("POST", opt("trUrl").replace(/\/+$/, "").replace(/\/translate$/, "") + "/translate")
			x.setRequestHeader("Content-Type", "application/json")
			const body = { q: list, source: "auto", target: to.substring(0, 2) === "zh" ? (to === "zh-TW" ? "zt" : "zh") : to, format: "text" }
			if (opt("trKey") !== "") body.api_key = opt("trKey")
			x.send(JSON.stringify(body))
		} else {
			x.open("POST", "https://translate.googleapis.com/translate_a/t?client=gtx&sl=auto&tl=" + encodeURIComponent(to) + "&format=text")
			x.setRequestHeader("Content-Type", "application/x-www-form-urlencoded")
			x.send(list.map(t => "q=" + encodeURIComponent(t)).join("&"))
		}
	}

	// ---------- search ----------
	readonly property var engines: ({
		"DuckDuckGo": ["https://duckduckgo.com/?q=%s", "https://duckduckgo.com/ac/?type=list&q=%s"],
		"Google": ["https://www.google.com/search?q=%s", "https://suggestqueries.google.com/complete/search?client=firefox&q=%s"],
		"Bing": ["https://www.bing.com/search?q=%s", "https://api.bing.com/osjson.aspx?query=%s"],
		"Brave": ["https://search.brave.com/search?q=%s", "https://search.brave.com/api/suggest?q=%s"],
		"Ecosia": ["https://www.ecosia.org/search?q=%s", "https://ac.ecosia.org/autocomplete?type=list&q=%s"],
		"Startpage": ["https://www.startpage.com/sp/search?query=%s", ""]
	})
	// What typing in the address field means: an address is opened, anything else is searched for.
	function resolve(text) {
		const t = text.trim()
		if (t === "") return ""
		if (/^[a-z][a-z0-9+.-]*:/i.test(t) && !/^localhost:|^[^\/\s]+\.[a-z]{2,}:\d/i.test(t)) return t
		if (!/\s/.test(t) && (/^localhost(:\d+)?(\/|$)/i.test(t) || /^[^\/\s]+\.[a-z0-9-]{2,}(:\d+)?(\/|$)/i.test(t) || /^\d+\.\d+\.\d+\.\d+/.test(t)))
			return (/^localhost|^\d+\.\d+\.\d+\.\d+/i.test(t) ? "http://" : "https://") + t
		return engines[opt("engine")][0].replace("%s", encodeURIComponent(t))
	}
	function host(u) { const m = /^[a-z]+:\/\/([^\/?#]+)/i.exec(u || ""); return m ? m[1].replace(/^www\./, "") : "" }
	function suggest(q, done) {
		const api = engines[opt("engine")][1]
		if (!opt("suggest") || api === "" || q.trim() === "") { done([]); return }
		const x = new XMLHttpRequest()
		x.onreadystatechange = () => {
			if (x.readyState !== 4) return
			try { const r = JSON.parse(x.responseText); done((Array.isArray(r[1]) ? r[1] : []).slice(0, 5).map(s => typeof s === "string" ? s : s.q || "")) } catch (e) { done([]) }
		}
		x.open("GET", api.replace("%s", encodeURIComponent(q))); x.send()
	}

	// ---------- bookmarks, Reading List ----------
	readonly property var favs: db.extra.favs || [
		{ t: "Wikipedia", u: "https://www.wikipedia.org/" }, { t: "GitHub", u: "https://github.com/" },
		{ t: "YouTube", u: "https://www.youtube.com/" }, { t: "DuckDuckGo", u: "https://duckduckgo.com/" },
		{ t: "Reddit", u: "https://www.reddit.com/" }, { t: "OpenStreetMap", u: "https://www.openstreetmap.org/" },
		{ t: "Flathub", u: "https://flathub.org/" }, { t: "Internet Archive", u: "https://archive.org/" }]
	readonly property var marks: db.extra.marks || []          // [{ t, u, f }] f = folder name, "" for none
	readonly property var folders: db.extra.folders || []
	readonly property var reading: db.extra.reading || []      // [{ t, u, d, at, read }]
	function isFav(u) { return favs.some(b => b.u === u) }
	function isMarked(u) { return isFav(u) || marks.some(b => b.u === u) }
	function addFav(t, u) { if (!isFav(u)) remember("favs", favs.concat([{ t: t || host(u), u: u }])) }
	function addMark(t, u, f) { remember("marks", marks.filter(b => b.u !== u).concat([{ t: t || host(u), u: u, f: f || "" }])) }
	function removeMark(u) { remember("marks", marks.filter(b => b.u !== u)); remember("favs", favs.filter(b => b.u !== u)) }
	function addFolder(n) { n = n.trim(); if (n !== "" && folders.indexOf(n) < 0) remember("folders", folders.concat([n])) }
	function removeFolder(n) { remember("folders", folders.filter(x => x !== n)); remember("marks", marks.filter(b => b.f !== n)) }
	function inReading(u) { return reading.some(r => r.u === u) }
	function addReading(t, u, d) { if (u !== "" && !inReading(u)) remember("reading", [{ t: t || host(u), u: u, d: d || "", at: Date.now(), read: false }].concat(reading)) }
	function removeReading(u) { remember("reading", reading.filter(r => r.u !== u)) }
	function markRead(u, read) { remember("reading", reading.map(r => r.u === u ? Object.assign({}, r, { read: read }) : r)) }

	// ---------- website icons we have met, by site ----------
	readonly property var icons: db.extra.icons || ({})
	function iconFor(u) { return icons[host(u)] || "" }
	function noteIcon(u, icon) {
		const h = host(u)
		if (h === "" || icon === "" || icons[h] === icon) return
		const m = Object.assign({}, icons); m[h] = icon
		const keys = Object.keys(m); if (keys.length > 400) delete m[keys[0]]
		remember("icons", m)
	}

	// ---------- per-site choices: zoom, dark version, hidden items ----------
	readonly property var sites: db.extra.sites || ({})
	function site(h) { return sites[h] || ({}) }
	function setSite(h, k, v) {
		if (h === "") return
		const s = Object.assign({}, sites), one = Object.assign({}, s[h] || {})
		if (v === undefined || v === null) delete one[k]; else one[k] = v
		if (Object.keys(one).length === 0) delete s[h]; else s[h] = one
		remember("sites", s)
	}

	// ---------- history ----------
	readonly property var history: hist.items
	function visit(u, t) {
		if (!/^https?:/.test(u)) return
		const l = hist.items.slice()
		if (l.length > 0 && l[0].u === u) { l[0] = { u: u, t: t || l[0].t, at: Date.now() }; hist.items = l; return }
		l.unshift({ u: u, t: t || u, at: Date.now() })
		if (l.length > 4000) l.length = 4000
		hist.items = l
	}
	function clearHistory(ms) {   // ms = how far back; 0 = everything
		hist.items = ms === 0 ? [] : hist.items.filter(h => h.at < Date.now() - ms)
		if (ms === 0) { remember("closed", []); normal.clearHttpCache() }
	}
	function forget(u) { hist.items = hist.items.filter(h => h.u !== u) }
	function clearWebsiteData() { shield.clearCookies(); normal.clearHttpCache() }
	// Pages opened most often, for the Start Page.
	readonly property var frequent: {
		const n = {}, first = {}
		for (const h of hist.items) { const k = host(h.u); if (k === "") continue; n[k] = (n[k] || 0) + 1; if (!first[k]) first[k] = h }
		return Object.keys(n).filter(k => n[k] >= 3 && !favs.some(f => host(f.u) === k)).sort((a, b) => n[b] - n[a]).slice(0, 8)
			.map(k => ({ t: k, u: "https://" + (/^https?:\/\/www\./.test(first[k].u) ? "www." : "") + k + "/" }))
	}
	onReadyChanged: {
		if (!ready) return
		loadExtensions()
		const keep = ({ day: 864e5, week: 6048e5, month: 2592e6, year: 31536e6 })[opt("keepHistory")]
		if (keep && hist.items.some(h => h.at < Date.now() - keep)) hist.items = hist.items.filter(h => h.at >= Date.now() - keep)
	}

	// ---------- Tab Groups, the last session, closed tabs ----------
	readonly property var groups: db.extra.groups || []        // [{ id, name, tabs: [{ u, t, p }] }]
	function saveGroup(id, name, tabs) {
		const l = groups.slice(), i = l.findIndex(g => g.id === id)
		if (i >= 0) l[i] = { id: id, name: name || l[i].name, tabs: tabs }; else l.push({ id: id, name: name, tabs: tabs })
		remember("groups", l)
	}
	function removeGroup(id) { remember("groups", groups.filter(g => g.id !== id)) }
	function group(id) { return groups.find(g => g.id === id) || null }
	readonly property var session: db.extra.session || null    // { tabs: [{ u, t, p }], current, group }
	function saveSession(s) { remember("session", s) }
	readonly property var closed: db.extra.closed || []        // [{ u, t }] newest first
	function addClosed(t, u) { if (/^https?:/.test(u)) remember("closed", [{ t: t, u: u }].concat(closed.filter(c => c.u !== u)).slice(0, 12)) }
	function takeClosed() { if (closed.length === 0) return null; const c = closed[0]; remember("closed", closed.slice(1)); return c }

	// ---------- privacy count ----------
	readonly property var stats: db.extra.stats || ({ days: {}, top: {} })
	property var pending: ({ n: 0, top: {} })
	readonly property int blockedWeek: {
		let n = pending.n
		for (let i = 0; i < 7; i++) n += stats.days[day(Date.now() - i * 864e5)] || 0
		return n
	}
	readonly property var topTrackers: Object.keys(stats.top || {}).sort((a, b) => stats.top[b] - stats.top[a]).slice(0, 8).map(k => ({ name: k, n: stats.top[k] }))
	signal trackerBlocked(string tracker, string page)
	function day(ms) { return Qt.formatDate(new Date(ms), "yyyy-MM-dd") }
	function count(tracker, page) {
		const p = { n: pending.n + 1, top: pending.top }
		p.top[tracker] = (p.top[tracker] || 0) + 1
		pending = p
		flush.start()
		trackerBlocked(tracker, page)
	}
	Timer {
		id: flush; interval: 8000
		onTriggered: {
			const s = { days: Object.assign({}, data.stats.days), top: Object.assign({}, data.stats.top) }, today = data.day(Date.now())
			s.days[today] = (s.days[today] || 0) + data.pending.n
			for (const k in data.pending.top) s.top[k] = (s.top[k] || 0) + data.pending.top[k]
			for (const d in s.days) if (d < data.day(Date.now() - 30 * 864e5)) delete s.days[d]
			data.pending = { n: 0, top: {} }
			data.remember("stats", s)
		}
	}

	// ---------- the engine ----------
	readonly property WebEngineProfile normal: normalProfile
	readonly property alias secret: privateProfile
	function agent(p) { return p.httpUserAgent.replace(/ QtWebEngine\/[\d.]+/, "") }
	// The normal profile is made from a prototype, so that it is disk-based from its first moment:
	// a profile that starts in memory and is switched over crashes the engine when an extension is switched on.
	property WebEngineProfile normalProfile: null
	WebEngineProfilePrototype {
		id: normalProto
		storageName: "wacos-web" + data.tail
		persistentCookiesPolicy: WebEngineProfile.ForcePersistentCookies
		httpCacheType: WebEngineProfile.DiskHttpCache
		httpCacheMaximumSize: 200 * 1024 * 1024
		persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
	}
	Component.onCompleted: {
		const p = normalProto.instance()
		p.downloadPath = data.home + "/Downloads"
		p.httpUserAgent = data.agent(p)
		normalProfile = p
		if (data.ready) loadExtensions()
	}
	Binding {
		target: data.normalProfile; when: data.normalProfile !== null && data.ready
		property: "persistentCookiesPolicy"
		value: data.opt("cookies") === "session" ? WebEngineProfile.NoPersistentCookies : WebEngineProfile.ForcePersistentCookies
	}
	Connections { target: data.normalProfile; function onDownloadRequested(d) { data.download(d) } }
	WebEngineProfile {
		id: privateProfile
		storageName: "wacos-web-private" + data.tail
		offTheRecord: true
		downloadPath: data.home + "/Downloads"
		onDownloadRequested: d => data.download(d)
		Component.onCompleted: httpUserAgent = data.agent(privateProfile)
	}
	Shield {
		id: shield
		profile: normalProfile
		list: Qt.resolvedUrl("lib/trackers.txt").toString().replace("file://", "")
		blockTrackers: data.opt("trackers"); askNotToTrack: data.opt("gpc"); httpsFirst: data.opt("httpsFirst")
		onBlocked: (tracker, page) => data.count(tracker, page)
	}
	Shield {
		profile: privateProfile
		list: shield.list
		blockTrackers: true; askNotToTrack: true; httpsFirst: data.opt("httpsFirst")
		onBlocked: (tracker, page) => data.trackerBlocked(tracker, page)
	}
	function allowInsecure(h) { shield.allowInsecure(h) }

	// ---------- sync ----------
	WebSync { id: sync; store: data }
	readonly property alias sync: sync
	function applySynced(key, value, at) { remember(key, value, at) }

	// ---------- downloads ----------
	property var downloads: []      // download requests, newest first
	signal downloadStarted()
	function download(d) {
		d.accept()
		downloads = [d].concat(downloads)
		downloadStarted()
	}
	function clearDownloads() { downloads = downloads.filter(d => d.state === WebEngineDownloadRequest.DownloadInProgress) }
	readonly property bool downloading: downloads.some(d => d.state === WebEngineDownloadRequest.DownloadInProgress)
	function size(b) { return b < 1024 ? b + " bytes" : b < 1048576 ? (b / 1024).toFixed(0) + " KB" : b < 1073741824 ? (b / 1048576).toFixed(1) + " MB" : (b / 1073741824).toFixed(2) + " GB" }
}
