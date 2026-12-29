//@ pragma UseQApplication
//@ pragma AppId org.wacos.ActivityMonitor
import Quickshell
import Quickshell.Io
import QtQuick

// Activity Monitor: CPU, Memory, Energy, Disk and Network. A sortable, searchable process list with
// information, Quit and Force Quit, and a live graph. Samples come from /usr/bin/wacos-procs, only while open.
ShellRoot {
	AppWindow {
		id: win
		head: 30
		title: "Activity Monitor"
		implicitWidth: 800
		implicitHeight: 560
		minimumSize: Qt.size(660, 420)

		property int tab: 0
		readonly property var tabs: ["CPU", "Memory", "Energy", "Disk", "Network"]
		property string query: ""
		property bool mine: false
		property var sample: null
		property real selected: -1
		property var graphs: [[], [], [], [], []]   // one history a tab, newest last
		property var sortKey: ["cpu", "mem", "energy", "readRate", "cpu"]
		property bool ascending: false
		readonly property string me: Quickshell.env("USER") || ""

		function energy(r) { return r.cpu + ((r.readRate || 0) + (r.writeRate || 0)) / 5e6 }
		function bytes(n) {
			if (n === null || n === undefined) return "–"
			const u = ["B", "KB", "MB", "GB", "TB"]
			let i = 0
			while (n >= 1000 && i < 4) { n /= 1000; i++ }
			return n.toFixed(i < 2 ? 0 : i === 2 ? 1 : 2) + " " + u[i]
		}
		function clock(s) {
			const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = (s % 60).toFixed(2)
			return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + x.padStart(5, "0")
		}
		// [title, key, width, text of a row]
		readonly property var columns: {
			const pid = ["PID", "pid", 64, r => r.pid], user = ["User", "user", 90, r => r.user], threads = ["Threads", "threads", 66, r => r.threads]
			if (tab === 0) return [["% CPU", "cpu", 72, r => r.cpu.toFixed(1)], ["CPU Time", "time", 86, r => clock(r.time)], threads, pid, user]
			if (tab === 1) return [["Memory", "mem", 90, r => bytes(r.mem)], threads, pid, user]
			if (tab === 2) return [["Energy Impact", "energy", 100, r => energy(r).toFixed(1)], ["% CPU", "cpu", 72, r => r.cpu.toFixed(1)], pid, user]
			if (tab === 3) return [["Read/s", "readRate", 82, r => r.read === null ? "–" : bytes(r.readRate)], ["Written/s", "writeRate", 82, r => r.written === null ? "–" : bytes(r.writeRate)],
				["Bytes Read", "read", 90, r => bytes(r.read)], ["Bytes Written", "written", 96, r => bytes(r.written)], pid]
			return [["% CPU", "cpu", 72, r => r.cpu.toFixed(1)], pid, user]
		}
		readonly property var shown: {
			if (!sample) return []
			const q = query.trim().toLowerCase(), k = sortKey[tab], up = ascending
			const l = sample.rows.filter(r => (!mine || r.user === me) && (q === "" || r.name.toLowerCase().indexOf(q) >= 0 || String(r.pid) === q))
			const value = r => k === "energy" ? energy(r) : k === "name" || k === "user" ? String(r[k]).toLowerCase() : r[k] || 0
			return l.sort((a, b) => { const x = value(a), y = value(b); return x === y ? a.pid - b.pid : (x < y) === up ? -1 : 1 })
		}
		readonly property var chosen: sample ? sample.rows.find(r => r.pid === selected) || null : null
		function sortBy(k) {
			if (sortKey[tab] === k) ascending = !ascending
			else { const s = sortKey.slice(); s[tab] = k; sortKey = s; ascending = k === "name" || k === "user" || k === "pid" }
		}
		// The process the question named, not whatever is selected by the time it is answered.
		function end(force, pid) {
			const r = sample ? sample.rows.find(x => x.pid === pid) : null
			if (!r) return
			Quickshell.execDetached(["kill", force ? "-KILL" : "-TERM", String(r.pid)])
			selected = -1
		}
		function rowMenu(r, at) {
			selected = r.pid
			menu.popup(at.x, at.y, [["Get Info", () => info.open = true], null, ["Quit", () => confirm.ask(false)], ["Force Quit", () => confirm.ask(true)], null,
				["Copy Name", () => Quickshell.execDetached(["wl-copy", "--", r.name])], ["Copy PID", () => Quickshell.execDetached(["wl-copy", "--", String(r.pid)])],
				["Copy Command", () => Quickshell.execDetached(["wl-copy", "--", r.cmd || r.name])]])
		}

		Process {
			id: sampler
			command: ["wacos-procs"]
			running: true
			stdout: SplitParser {
				onRead: line => {
					let v; try { v = JSON.parse(line) } catch (e) { return }
					win.sample = v
					const busy = v.cpu.user + v.cpu.system
					const next = [busy, v.memory.used / v.memory.total * 100, busy, (v.disk.readRate + v.disk.writeRate), v.net.gotRate + v.net.sentRate]
					win.graphs = win.graphs.map((g, i) => g.slice(-59).concat([next[i]]))
					graph.requestPaint()
				}
			}
		}
		onTabChanged: graph.requestPaint()

		Item {
			anchors.fill: parent
			focus: true
			Shortcut { sequences: [StandardKey.Find]; onActivated: search.input.forceActiveFocus() }
			Keys.onPressed: e => {
				if (e.key === Qt.Key_Delete && win.chosen) confirm.ask(false)
				else if (e.key === Qt.Key_Down || e.key === Qt.Key_Up) {
					const i = win.shown.findIndex(r => r.pid === win.selected), n = Math.max(0, Math.min(win.shown.length - 1, i + (e.key === Qt.Key_Down ? 1 : -1)))
					if (win.shown[n]) { win.selected = win.shown[n].pid; list.positionViewAtIndex(n, ListView.Contain) }
				} else return
				e.accepted = true
			}

			// ---- toolbar ----
			Item {
				id: bar
				width: parent.width; height: 48
				Row {
					x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 4
					UiTool { icon: "x"; enabled: win.selected >= 0; onClicked: confirm.ask(false) }
					UiTool { icon: "info"; enabled: win.selected >= 0; onClicked: info.open = true }
					UiButton { text: win.mine ? "My Processes" : "All Processes"; height: 26; fontSize: 11; onClicked: win.mine = !win.mine }
				}
				UiSeg { anchors.centerIn: parent; anchors.horizontalCenterOffset: 14; model: win.tabs; current: win.tab; segHeight: 24; pad: 10; fontSize: 11; onPicked: i => { win.tab = i; win.ascending = false; current = Qt.binding(() => win.tab) } }
				UiField { id: search; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: 150; height: 28; icon: "search"; hint: "Search"; onEdited: t => win.query = t }
			}

			// ---- column headings ----
			Item {
				id: heads
				anchors { left: parent.left; right: parent.right; top: bar.bottom; leftMargin: 16; rightMargin: 16 }
				height: 22
				component Head: Text {
					property string key: ""
					readonly property bool on: win.sortKey[win.tab] === key
					color: on ? Theme.text : Theme.text2
					font { family: Theme.font; pixelSize: 11; weight: on ? Font.ExtraBold : Font.Bold }
					MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: win.sortBy(parent.key) }
				}
				Head { key: "name"; text: "Process Name" + (on ? (win.ascending ? " ▴" : " ▾") : "") }
				Row {
					anchors.right: parent.right
					Repeater {
						model: win.columns
						Head { required property var modelData; key: modelData[1]; width: modelData[2]; horizontalAlignment: Text.AlignRight; text: modelData[0] + (on ? (win.ascending ? " ▴" : " ▾") : "") }
					}
				}
			}
			ListView {
				id: list
				anchors { left: parent.left; right: parent.right; top: heads.bottom; bottom: foot.top; leftMargin: 8; rightMargin: 8 }
				clip: true
				model: win.shown.length
				boundsBehavior: Flickable.StopAtBounds
				delegate: Rectangle {
					id: pr
					required property int index
					readonly property var r: win.shown[index] || null
					readonly property bool on: r !== null && win.selected === r.pid
					width: ListView.view.width; height: 22; radius: 8
					color: on ? Theme.accent : (index % 2 ? "transparent" : Theme.dark ? Qt.rgba(1, 1, 1, 0.03) : Qt.rgba(0, 0, 0, 0.025))
					Text { x: 8; width: parent.width - cells.width - 24; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: pr.r ? pr.r.name : ""; color: pr.on ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Row {
						id: cells
						anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
						Repeater {
							model: win.columns
							Text { required property var modelData; width: modelData[2]; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: pr.r ? modelData[3](pr.r) : ""; color: pr.on ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12; features: { "tnum": 1 } } }
						}
					}
					MouseArea {
						anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton
						onClicked: m => { if (!pr.r) return; if (m.button === Qt.RightButton) win.rowMenu(pr.r, mapToItem(menu, m.x, m.y)); else win.selected = pr.r.pid }
						onDoubleClicked: { if (pr.r) { win.selected = pr.r.pid; info.open = true } }
					}
				}
			}
			Text { visible: !win.sample; anchors.centerIn: list; text: "Reading…"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }

			// ---- summary and graph ----
			Rectangle {
				id: foot
				anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
				height: 92; radius: 22; color: win.card
				readonly property var pairs: {
					const s = win.sample
					if (!s) return []
					const n = s.rows.length, threads = s.rows.reduce((a, r) => a + r.threads, 0)
					if (win.tab === 0) return ["User", s.cpu.user.toFixed(1) + "%", "System", s.cpu.system.toFixed(1) + "%", "Idle", s.cpu.idle.toFixed(1) + "%", "Threads", String(threads), "Processes", String(n), "Cores", String(s.cores)]
					if (win.tab === 1) return ["Physical Memory", win.bytes(s.memory.total), "Memory Used", win.bytes(s.memory.used), "Cached Files", win.bytes(s.memory.cached), "Swap Used", win.bytes(s.memory.swap), "Compressed", win.bytes(s.memory.compressed), "Processes", String(n)]
					if (win.tab === 2) return ["CPU Load", (s.cpu.user + s.cpu.system).toFixed(1) + "%", "Top App", n ? s.rows.reduce((a, r) => win.energy(r) > win.energy(a) ? r : a).name : "–", "Processes", String(n)]
					if (win.tab === 3) return ["Reads in", String(s.disk.reads), "Data read", win.bytes(s.disk.read), "Data read/s", win.bytes(s.disk.readRate), "Writes out", String(s.disk.writes), "Data written", win.bytes(s.disk.written), "Data written/s", win.bytes(s.disk.writeRate)]
					return ["Packets in", String(s.net.packetsIn), "Data received", win.bytes(s.net.got), "Received/s", win.bytes(s.net.gotRate), "Packets out", String(s.net.packetsOut), "Data sent", win.bytes(s.net.sent), "Sent/s", win.bytes(s.net.sentRate)]
				}
				Grid {
					id: stats
					x: 18; y: 12; columns: foot.pairs.length > 6 ? 4 : 2; rowSpacing: 6; columnSpacing: 10
					Repeater {
						model: foot.pairs.length
						Text {
							required property int index
							width: index % 2 ? 68 : 104; elide: Text.ElideRight
							horizontalAlignment: index % 2 ? Text.AlignRight : Text.AlignLeft
							// The list reads down the first column, then down the second.
							readonly property int at: foot.pairs.length <= 6 ? index : (index % 4 < 2 ? Math.floor(index / 4) * 2 : 6 + Math.floor(index / 4) * 2) + index % 2
							text: foot.pairs[at] || ""
							color: index % 2 ? Theme.text : Theme.text2
							font { family: Theme.font; pixelSize: 12; weight: index % 2 ? Font.Bold : Font.Medium; features: { "tnum": 1 } }
						}
					}
				}
				Item {
					anchors { left: stats.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 20; margins: 10 }
					Text { text: ["CPU Load", "Memory Pressure", "Energy Impact", "Disk Activity", "Network Activity"][win.tab]; color: Theme.text2; font { family: Theme.font; pixelSize: 10; weight: Font.Bold } }
					Canvas {
						id: graph
						anchors { fill: parent; topMargin: 15 }
						onPaint: {
							const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
							const d = win.graphs[win.tab]; if (d.length < 2) return
							// Percentages run to 100; byte rates to their own recent peak.
							const top = win.tab < 3 ? 100 : Math.max(100000, Math.max(...d))
							const x = i => width - (d.length - 1 - i) * (width / 59), y = v => height - 1 - Math.min(1, v / top) * (height - 2)
							ctx.beginPath(); ctx.moveTo(x(0), height)
							for (let i = 0; i < d.length; i++) ctx.lineTo(x(i), y(d[i]))
							ctx.lineTo(x(d.length - 1), height); ctx.closePath()
							const tint = ["#32d74b", "#ffd60a", "#32d74b", "#0a84ff", "#bf5af2"][win.tab]
							ctx.globalAlpha = 0.22; ctx.fillStyle = tint; ctx.fill()
							ctx.globalAlpha = 1; ctx.strokeStyle = tint; ctx.lineWidth = 1.5; ctx.beginPath()
							for (let i = 0; i < d.length; i++) { if (i === 0) ctx.moveTo(x(i), y(d[i])); else ctx.lineTo(x(i), y(d[i])) }
							ctx.stroke()
						}
						onWidthChanged: requestPaint()
					}
				}
			}

			UiSheet {
				id: confirm
				cardWidth: 340; cardHeight: 150
				property bool force: false
				property string who: ""
				property real pid: -1
				function ask(f) { if (!win.chosen) return; force = f; who = win.chosen.name; pid = win.chosen.pid; open = true }
				Column {
					x: 20; y: 18; width: parent.width - 40; spacing: 8
					Text { width: parent.width; wrapMode: Text.WordWrap; text: (confirm.force ? "Force quit “" : "Quit “") + confirm.who + "”?"; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
					Text { width: parent.width; wrapMode: Text.WordWrap; text: confirm.force ? "Unsaved changes will be lost." : "The process is asked to close."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 14 } spacing: 8
					UiButton { text: "Cancel"; onClicked: confirm.close() }
					UiButton { visible: !confirm.force; text: "Force Quit"; onClicked: { win.end(true, confirm.pid); confirm.close() } }
					UiButton { text: confirm.force ? "Force Quit" : "Quit"; kind: "accent"; onClicked: { win.end(confirm.force, confirm.pid); confirm.close() } }
				}
			}
			UiSheet {
				id: info
				cardWidth: 400; cardHeight: 340
				readonly property var r: win.chosen
				Column {
					x: 20; y: 18; width: parent.width - 40; spacing: 7
					Text { width: parent.width; elide: Text.ElideRight; text: info.r ? info.r.name : "The process has ended"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
					Repeater {
						model: info.r ? [["PID", info.r.pid], ["Parent PID", info.r.parent], ["User", info.r.user], ["% CPU", info.r.cpu.toFixed(1)], ["CPU Time", win.clock(info.r.time)], ["Memory", win.bytes(info.r.mem)], ["Threads", info.r.threads], ["Bytes Read", win.bytes(info.r.read)], ["Bytes Written", win.bytes(info.r.written)]] : []
						Row {
							required property var modelData
							Text { width: 110; text: modelData[0]; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
							Text { text: modelData[1]; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						}
					}
					Text { width: parent.width; wrapMode: Text.WrapAnywhere; maximumLineCount: 3; elide: Text.ElideRight; text: info.r ? info.r.cmd : ""; color: Theme.text2; font { family: "monospace"; pixelSize: 10 } }
				}
				UiButton { anchors { right: parent.right; bottom: parent.bottom; margins: 14 } text: "Done"; kind: "accent"; onClicked: info.close() }
			}
			UiMenu { id: menu }
		}
	}
}
