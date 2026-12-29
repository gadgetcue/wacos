import QtQuick
import Quickshell

// Sync for one profile of the Web app. Bookmarks, the Reading List, Tab Groups and the list of open tabs
// are kept in one file that every computer reads and writes, in a folder another service already carries
// between your computers (Syncthing, Nextcloud, Dropbox ...) or on a WebDAV server.
// For each kind of thing the copy changed last wins. Passwords and history never leave the computer.
Item {
	id: sync
	visible: false
	required property var store
	readonly property string mode: store.opt("syncMode")          // off, folder or dav
	readonly property bool on: mode === "folder" ? store.opt("syncFolder") !== "" : mode === "dav" ? store.opt("syncUrl") !== "" : false
	readonly property string fileName: "wacos-web-sync" + store.tail + ".json"
	readonly property string device: store.root.extra.device || ""
	readonly property string deviceName: store.opt("syncDevice") || Quickshell.env("HOSTNAME") || "WacOS computer"
	property bool busy: false
	property string error: ""
	property double last: 0
	property var others: []           // other computers: [{ name, at, tabs: [{ t, u }] }]
	property string davPassword: ""
	property string davFor: ""        // the server and user that password belongs to
	function davWho() { return store.opt("syncUser") + " " + store.opt("syncUrl") }

	function soon() { if (on) later.restart() }
	Timer { id: later; interval: 15000; onTriggered: sync.now() }
	Timer { interval: 300000; repeat: true; running: sync.on; onTriggered: sync.now() }
	Connections { target: sync.store; function onReadyChanged() { if (sync.store.ready && sync.on) later.restart() } }
	onOnChanged: if (on && store.ready) later.restart()

	function place() { return mode === "folder" ? ["folder", store.opt("syncFolder")] : ["dav", store.opt("syncUrl")] }
	function env(done) {
		if (mode !== "dav" || store.opt("syncUser") === "") { done(null); return }
		if (davPassword !== "" && davFor === davWho()) { done({ WACOS_SYNC_AUTH: store.opt("syncUser") + ":" + davPassword }); return }
		store.run(["wacos-keyring", "get", "sync", store.host(store.opt("syncUrl")), store.opt("syncUser")], "", null, (code, out) => {
			davPassword = code === 0 ? out.replace(/\n$/, "") : ""
			davFor = davWho()
			done({ WACOS_SYNC_AUTH: store.opt("syncUser") + ":" + davPassword })
		})
	}
	function setDavPassword(p) {
		davPassword = p; davFor = davWho()
		store.run(["wacos-keyring", "store", "sync", store.host(store.opt("syncUrl")), store.opt("syncUser")], p, null, null)
	}
	function now() {
		if (!on || busy || !store.ready) return
		if (device === "") store.root.remember("device", "d" + Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36))
		busy = true
		const where = place()
		env(e => store.run(["wacos-websync", "get", where[0], where[1], fileName], "", e, (code, out, err) => {
			if (code !== 0) { busy = false; error = err || "The sync file could not be read."; return }
			let remote = { v: 1, keys: {}, devices: {} }
			if (out.trim() !== "") { try { const r = JSON.parse(out); if (r && r.keys) remote = r } catch (x) { busy = false; error = "The sync file is damaged. Remove " + fileName + " to start again."; return } }
			merge(remote, where, e)
		}))
	}
	function merge(remote, where, e) {
		const mods = store.extra.mods || {}, out = { v: 1, keys: {}, devices: remote.devices || {} }
		let changed = false
		for (const k of store.synced) {
			const have = store.extra[k], full = Array.isArray(have) ? have.length > 0 : !!have && Object.keys(have).length > 0
			// things kept from before sync was switched on count as old, so a newer copy elsewhere wins
			const r = remote.keys[k], mine = mods[k] || (full ? 1 : 0)
			if (r && r.at > mine) { store.applySynced(k, r.v, r.at); out.keys[k] = r }
			else if (mine > 0 && (!r || mine > r.at)) { out.keys[k] = { at: mine, v: store.extra[k] }; changed = true }
			else if (r) out.keys[k] = r
		}
		// the tabs open here, for the other computers to see
		const s = store.extra.session, tabs = s && s.plain ? s.plain.slice(0, 60).map(t => ({ t: t.t, u: t.u })) : []
		const old = out.devices[device]
		if (!old || old.name !== deviceName || JSON.stringify(old.tabs) !== JSON.stringify(tabs)) { out.devices[device] = { name: deviceName, at: Date.now(), tabs: tabs }; changed = true }
		for (const d in out.devices) if (d !== device && out.devices[d].at < Date.now() - 30 * 864e5) { delete out.devices[d]; changed = true }
		others = Object.keys(out.devices).filter(d => d !== device).map(d => out.devices[d]).filter(d => d.tabs && d.tabs.length > 0)
		if (!changed) { busy = false; error = ""; last = Date.now(); return }
		store.run(["wacos-websync", "put", where[0], where[1], fileName], JSON.stringify(out), e, (code, o, err) => {
			busy = false
			error = code === 0 ? "" : (err || "The sync file could not be written.")
			if (code === 0) last = Date.now()
		})
	}
}
