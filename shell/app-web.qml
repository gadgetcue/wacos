//@ pragma UseQApplication
//@ pragma AppId org.wacos.Web
import Quickshell
import Quickshell.Io
import QtQuick

// Web, the browser of WacOS. This file holds what all its windows share and opens the windows;
// one window is WebWindow.qml. It needs the web engine helper (see /usr/bin/wacos-app).
ShellRoot {
	id: app
	// Never reload while running: an update of these files must not throw the open tabs away.
	settings.watchFiles: false
	WebData { id: shared }

	ListModel { id: wins }      // one entry per open window
	property int made: 0
	function openWindow(o) {
		o = o || {}
		const normal = !o.priv && !o.app
		let hasMain = false
		for (let i = 0; i < wins.count; i++) if (wins.get(i).rmain) hasMain = true
		wins.append({ wid: ++made, rpriv: !!o.priv, rapp: o.app || "", urls: JSON.stringify(o.urls || []), rmain: normal && !hasMain })
	}
	function closeWindow(wid) {
		for (let i = 0; i < wins.count; i++) if (wins.get(i).wid === wid) { wins.remove(i); break }
		if (wins.count === 0) quit.start()
	}
	// give the saved files a moment to be written before leaving
	Timer { id: quit; interval: 300; onTriggered: if (wins.count === 0) Qt.quit() }
	function front() { return inst.count > 0 ? inst.objectAt(inst.count - 1) : null }

	Instantiator {
		id: inst
		model: wins
		delegate: WebWindow {
			required property int wid
			required property string urls
			required property string rapp
			required property bool rpriv
			required property bool rmain
			store: shared
			startUrls: JSON.parse(urls)
			appUrl: rapp
			priv: rpriv
			main: rmain
			onWantWindow: o => app.openWindow(o)
			onShut: app.closeWindow(wid)
		}
	}

	// The first window opens once the saved files have been read, which is shortly after this file has loaded.
	property bool begun: false
	Component.onCompleted: if (shared.ready) begin()
	Connections { target: shared; function onReadyChanged() { if (shared.ready) app.begin() } }
	function begin() {
		if (begun) return
		begun = true
		const url = Quickshell.env("WACOS_WEB_URL") || "", kind = Quickshell.env("WACOS_WEB_KIND") || ""
		if (kind === "app" && url !== "") openWindow({ app: url })
		else if (kind === "private") openWindow({ priv: true, urls: url !== "" ? [url] : [] })
		else openWindow({ urls: url !== "" ? [shared.resolve(url)] : [] })
	}

	// A second launch does not start a second copy: it talks to this one.
	IpcHandler {
		target: "web"
		function open(url: string): void {
			const w = app.front()
			if (w && !w.priv && w.appUrl === "") { if (url !== "") w.newTab(shared.resolve(url), {}); else w.newTab("", {}) }
			else app.openWindow({ urls: url !== "" ? [shared.resolve(url)] : [] })
		}
		function window(url: string): void { app.openWindow({ urls: url !== "" ? [shared.resolve(url)] : [] }) }
		function secret(url: string): void { app.openWindow({ priv: true, urls: url !== "" ? [shared.resolve(url)] : [] }) }
		function webapp(url: string): void { app.openWindow({ app: url }) }
		// change a setting from outside, e.g. `option layout vertical`; true/false and numbers are understood
		function option(key: string, value: string): void { shared.setOpt(key, value === "true" ? true : value === "false" ? false : (value !== "" && !isNaN(Number(value))) ? Number(value) : value) }
	}
}
