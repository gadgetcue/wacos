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

	AppStore { id: db; name: "web" }
	AppStore { id: hist; name: "web-history" }   // items: [{ u, t, at }] newest first

	// Nothing is read or changed before both saved files have arrived.
	readonly property bool ready: db.ready && hist.ready
	function remember(key, value) { const e = Object.assign({}, db.extra); e[key] = value; db.extra = e }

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
		startFavs: true, startFrequent: true, startPrivacy: true, startReading: true, startClosed: true, startBg: "none"
	})
	readonly property var settings: db.extra.settings || ({})
	function opt(k) { return settings[k] !== undefined ? settings[k] : defaults[k] }
	function setOpt(k, v) { const s = Object.assign({}, settings); s[k] = v; remember("settings", s) }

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
	readonly property alias normal: normalProfile
	readonly property alias secret: privateProfile
	function agent(p) { return p.httpUserAgent.replace(/ QtWebEngine\/[\d.]+/, "") }
	WebEngineProfile {
		id: normalProfile
		storageName: "wacos-web"
		offTheRecord: false
		persistentCookiesPolicy: data.opt("cookies") === "session" ? WebEngineProfile.NoPersistentCookies : WebEngineProfile.ForcePersistentCookies
		httpCacheType: WebEngineProfile.DiskHttpCache
		httpCacheMaximumSize: 200 * 1024 * 1024
		persistentPermissionsPolicy: WebEngineProfile.StoreOnDisk
		downloadPath: data.home + "/Downloads"
		onDownloadRequested: d => data.download(d)
		Component.onCompleted: httpUserAgent = data.agent(normalProfile)
	}
	WebEngineProfile {
		id: privateProfile
		storageName: "wacos-web-private"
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
