//@ pragma UseQApplication
//@ pragma AppId org.wacos.PCManager
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Shapes

// PC Manager: health check and Boost, cleanup, storage and large files, processes, apps to remove,
// security, Game Boost and a space map. The reading and removing is done by /usr/bin/wacos-pcm.
// Anything that deletes or switches something off asks first.
ShellRoot {
	AppWindow {
		id: win
		title: "PC Manager"
		implicitWidth: 920
		implicitHeight: 640
		minimumSize: Qt.size(720, 480)

		AppStore { id: db; name: "pcmanager" }
		property string page: "overview"
		property var status: null
		property var junk: []
		property var ticked: ({})
		property var large: []
		property var apps: []
		property var security: []
		property var procs: []
		property var map: []
		property string mapAt: Quickshell.env("HOME")
		property bool gameOn: !!(db.extra || {}).game
		property var busy: ({})            // which lists are being read
		property string working: ""        // a long job in progress
		property string flash: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 4500; onTriggered: win.flash = "" }
		function setBusy(k, v) { const b = Object.assign({}, busy); b[k] = v; busy = b }
		function count(n, unit) { return n + " " + unit + (n === 1 ? "" : "s") }
		function size(b) { if (b >= 1073741824) return (b / 1073741824).toFixed(1) + " GB"; if (b >= 1048576) return (b / 1048576).toFixed(0) + " MB"; return Math.ceil(b / 1024) + " KB" }

		component Job: Process {
			id: jobRoot
			property string key: ""
			property var got: null
			stdout: StdioCollector {
				onStreamFinished: {
					win.setBusy(jobRoot.key, false)
					let v; try { v = JSON.parse(text) } catch (e) { win.say("That didn't work"); return }
					if (jobRoot.got) jobRoot.got(v)
				}
			}
		}
		Job { id: statusJob; key: "status"; got: v => win.status = v }
		Job { id: junkJob; key: "junk"; got: v => { win.junk = v; const t = {}; for (const g of v) t[g.id] = g.safe && g.bytes > 0; win.ticked = t } }
		Job { id: largeJob; key: "large"; got: v => win.large = v }
		Job { id: appsJob; key: "apps"; got: v => win.apps = v }
		Job { id: secJob; key: "security"; got: v => win.security = v }
		// a folder clicked while the last one was still being measured is read as soon as that is done
		Job { id: mapJob; key: "map"; got: v => win.map = v; onExited: Qt.callLater(() => { if (mapJob.command[2] !== win.mapAt) win.read("map") }) }
		Job {
			id: cleanJob; key: "clean"
			got: v => { win.working = ""; win.say("Freed " + win.size(v.freed)); win.read("junk"); win.read("status") }
		}
		Job {
			id: boostJob; key: "boost"
			got: v => { win.working = ""; win.say("Freed " + win.size(v.files) + " of files" + (v.memory > 10485760 ? " and " + win.size(v.memory) + " of memory" : "")); win.read("status") }
		}
		Job {
			id: gameJob; key: "game"
			property bool want: false
			got: v => { win.working = ""; if (v.ok) { win.gameOn = want; db.extra = { game: want }; db.save(); win.say(want ? "Game Boost is on" : "Game Boost is off") } else win.say(v.why || "Couldn't change the power mode") }
		}
		function start(job, args) { if (job.running) return; setBusy(job.key, true); job.command = ["wacos-pcm"].concat(args); job.running = true }
		function read(what) {
			if (what === "status") start(statusJob, ["status"])
			else if (what === "junk") start(junkJob, ["junk"])
			else if (what === "large") start(largeJob, ["large"])
			else if (what === "apps") start(appsJob, ["apps"])
			else if (what === "security") start(secJob, ["security"])
			else if (what === "map") start(mapJob, ["map", mapAt])
		}
		function boost() { working = "Boosting…"; start(boostJob, ["boost"]) }
		function clean() {
			const ids = junk.filter(g => ticked[g.id]).map(g => g.id); if (ids.length === 0) { say("Nothing selected to clean."); return }
			working = "Cleaning…"; start(cleanJob, ["clean"].concat(ids))
		}
		function ask(title, text, label, then) { confirm.head = title; confirm.text = text; confirm.label = label; confirm.then = then; confirm.open = true }
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }
		Process {
			id: after
			property var then: null
			onExited: code => { const f = then; then = null; win.working = ""; if (f) f(code) }
		}
		function run(cmd, note, then) { if (after.running) return; working = note; after.then = then; after.command = cmd; after.running = true }

		// Processes, read while their page is open.
		property string sortBy: "cpu"
		property string procQuery: ""
		Process {
			id: ps
			command: ["ps", "-eo", "pid=,user:32=,pcpu=,rss=,comm=", "--sort=-pcpu"]
			stdout: StdioCollector {
				onStreamFinished: {
					const me = Quickshell.env("USER"), out = []
					for (const line of text.split("\n")) {
						const p = line.trim().split(/\s+/); if (p.length < 5) continue
						out.push({ pid: parseInt(p[0]), user: p[1], cpu: parseFloat(p[2]), mem: parseInt(p[3]) * 1024, name: p.slice(4).join(" "), mine: p[1] === me })
					}
					win.procs = out
				}
			}
		}
		Timer { interval: 2500; repeat: true; running: win.page === "processes"; triggeredOnStart: true; onTriggered: ps.running = true }
		readonly property var shownProcs: procs.filter(p => p.name.toLowerCase().indexOf(procQuery.toLowerCase()) >= 0).sort((a, b) => sortBy === "cpu" ? b.cpu - a.cpu : sortBy === "mem" ? b.mem - a.mem : a.name.localeCompare(b.name)).slice(0, 200)

		onPageChanged: {
			flash = ""
			if (page === "overview") read("status")
			else if (page === "cleanup") read("junk")
			else if (page === "storage") { read("status"); read("large") }
			else if (page === "apps") read("apps")
			else if (page === "security") read("security")
			else if (page === "map") read("map")
		}
		Component.onCompleted: read("status")

		// ---- Shared pieces ----
		component Card: Rectangle { radius: 20; color: win.card; implicitWidth: parent ? parent.width : 100 }
		component Head: Item {
			property string text: ""
			property string note: ""
			width: parent ? parent.width : 100; height: note !== "" ? 54 : 34
			Text { text: parent.text; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.ExtraBold } }
			Text { y: 32; width: parent.width; text: parent.note; elide: Text.ElideRight; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		}
		component Spinner: Item {
			width: 16; height: 16
			Ico { anchors.centerIn: parent; name: "restart"; size: 15; color: Theme.text2 }
			RotationAnimator on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: parent.visible }
		}
		component Loading: Row { property bool on: false; visible: on; spacing: 8; Spinner {} Text { text: "Loading…"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } } }
		component Bar: Rectangle {
			property real part: 0
			property color tint: Theme.accent
			height: 8; radius: 4; color: Theme.fill
			Rectangle { width: Math.max(parent.part > 0 ? 8 : 0, parent.width * Math.min(1, parent.part)); height: parent.height; radius: 4; color: parent.tint; Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } } }
		}
		component ListRow: Rectangle {
			default property alias content: inner.data
			width: parent ? parent.width : 100; height: 52; radius: 14
			color: lm.containsMouse ? Theme.fill : "transparent"
			property alias area: lm
			Behavior on color { ColorAnimation { duration: Theme.fast } }
			MouseArea { id: lm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton }
			Item { id: inner; anchors { fill: parent; leftMargin: 14; rightMargin: 12 } }
		}

		Item {
			id: root
			anchors.fill: parent
			focus: true

			// ---- Sidebar ----
			Item {
				id: side
				width: 216; height: parent.height
				SidePanel {}
				Column {
					anchors { fill: parent; topMargin: 48 }
					Repeater {
						model: [["overview", "Overview", "heartpulse", "#ff375f"], ["cleanup", "Cleanup", "broom", "#ff9f0a"], ["storage", "Storage", "disk", "#8e8e93"], ["processes", "Processes", "cpu", "#0a84ff"], ["apps", "Apps", "apps", "#bf5af2"], ["security", "Security", "shield", "#30d158"], ["game", "Game Boost", "games", "#ff453a"], ["map", "Space Map", "grid", "#40c8e0"]]
						SideRow {
							required property var modelData
							label: modelData[1]; icon: modelData[2]; tint: modelData[3]
							selected: win.page === modelData[0]
							onClicked: win.page = modelData[0]
						}
					}
				}
			}

			// ---- Pages ----
			Flickable {
				id: scroller
				anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 22; rightMargin: 22; topMargin: 16; bottomMargin: 12 }
				contentHeight: pages.implicitHeight + 24; clip: true; boundsBehavior: Flickable.StopAtBounds
				visible: win.page !== "processes"
				Item {
					id: pages
					width: parent.width
					implicitHeight: current ? current.implicitHeight : 0
					property Item current: ({ overview: overview, cleanup: cleanup, storage: storage, apps: appsPage, security: securityPage, game: gamePage, map: mapPage })[win.page] || null
					onCurrentChanged: { scroller.contentY = 0; fadeIn.restart() }
					NumberAnimation on opacity { id: fadeIn; from: 0; to: 1; duration: Theme.normal; easing.type: Easing.OutCubic }

					// Overview: a ring for health, Boost, and what needs attention.
					Column {
						id: overview
						visible: win.page === "overview"; width: parent.width; spacing: 14
						Head { text: "PC Manager" }
						Card {
							height: 232
							Item {
								id: ring
								x: 26; anchors.verticalCenter: parent.verticalCenter; width: 180; height: 180
								readonly property real part: win.status ? win.status.memUsed / Math.max(1, win.status.memTotal) : 0
								property real shown: part
								Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
								Shape {
									anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
									ShapePath { strokeColor: Theme.fill; strokeWidth: 14; fillColor: "transparent"; PathAngleArc { centerX: 90; centerY: 90; radiusX: 80; radiusY: 80; startAngle: 0; sweepAngle: 360 } }
									ShapePath { strokeColor: ring.shown > 0.85 ? "#ff453a" : Theme.accent; strokeWidth: 14; capStyle: ShapePath.RoundCap; fillColor: "transparent"; PathAngleArc { centerX: 90; centerY: 90; radiusX: 80; radiusY: 80; startAngle: -90; sweepAngle: Math.max(1, 360 * ring.shown) } }
								}
								RotationAnimator on rotation { from: 0; to: 360; duration: 1400; loops: Animation.Infinite; running: win.working === "Boosting…"; onRunningChanged: if (!running) ring.rotation = 0 }
								Column {
									anchors.centerIn: parent; rotation: -ring.rotation
									Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.status ? Math.round(ring.part * 100) + "%" : "–"; color: Theme.text; font { family: Theme.font; pixelSize: 34; weight: Font.Bold } }
									Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Memory"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
								}
							}
							Column {
								anchors { left: ring.right; leftMargin: 34; right: parent.right; rightMargin: 22; verticalCenter: parent.verticalCenter }
								spacing: 8
								Text { text: win.status ? win.status.health : "Checking your PC…"; color: win.status && win.status.issues.length > 0 ? "#ff9f0a" : Theme.text; font { family: Theme.font; pixelSize: 24; weight: Font.ExtraBold } }
								Text { width: parent.width; wrapMode: Text.WordWrap; visible: !!win.status; text: win.status ? win.size(win.status.memUsed) + " of " + win.size(win.status.memTotal) + " memory in use  ·  " + win.size(win.status.junk) + " of temporary files" : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
								Text { visible: !!win.status; text: win.status ? "On for " + (win.status.uptime >= 86400 ? win.count(Math.floor(win.status.uptime / 86400), "day") : win.status.uptime >= 3600 ? win.count(Math.floor(win.status.uptime / 3600), "hour") : win.count(Math.max(1, Math.floor(win.status.uptime / 60)), "minute")) + (win.status.battery ? "  ·  Battery " + win.status.battery.percent + "%" + (win.status.battery.health ? ", health " + win.status.battery.health + "%" : "") : "") : ""; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
								Item { width: 1; height: 4 }
								Row {
									spacing: 8
									UiButton { text: "Boost"; icon: "rocket"; kind: "accent"; height: 34; enabled: win.working === ""; onClicked: win.boost() }
									UiButton { text: "Health Check"; icon: "heartpulse"; height: 34; onClicked: win.read("status") }
								}
								Text { text: "Removes old temporary files and frees idle memory"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
							}
						}
						Card {
							visible: !!win.status && win.status.issues.length > 0
							height: issues.height + 16
							Column {
								id: issues
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.status ? win.status.issues : []
									ListRow {
										required property var modelData
										Ico { anchors.verticalCenter: parent.verticalCenter; name: "warn"; size: 18; color: "#ff9f0a" }
										Text { x: 32; anchors.verticalCenter: parent.verticalCenter; text: modelData.text; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
										UiButton { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Review"; height: 28; fontSize: 12; onClicked: win.page = modelData.page }
									}
								}
							}
						}
					}

					// Cleanup
					Column {
						id: cleanup
						visible: win.page === "cleanup"; width: parent.width; spacing: 12
						Head { text: "Cleanup"; note: "Selected: " + win.size(win.junk.filter(g => win.ticked[g.id]).reduce((a, g) => a + g.bytes, 0)) }
						Loading { on: !!win.busy.junk }
						Card {
							visible: win.junk.length > 0
							height: groupsCol.height + 16
							Column {
								id: groupsCol
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.junk
									ListRow {
										id: gr
										required property var modelData
										height: 58
										area.onClicked: { const t = Object.assign({}, win.ticked); t[modelData.id] = !t[modelData.id]; win.ticked = t }
										Rectangle {
											anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; radius: 10
											color: win.ticked[gr.modelData.id] ? Theme.accent : "transparent"; border { width: win.ticked[gr.modelData.id] ? 0 : 1.5; color: Theme.text2 }
											Behavior on color { ColorAnimation { duration: Theme.fast } }
											Ico { anchors.centerIn: parent; visible: !!win.ticked[gr.modelData.id]; name: "check"; size: 13; stroke: 2.4; color: "#ffffff" }
										}
										Text { x: 34; y: 12; text: gr.modelData.name + (gr.modelData.safe ? "" : "  ·  Check first"); color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
										Text { x: 34; y: 31; width: parent.width - 130; elide: Text.ElideRight; text: gr.modelData.detail; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
										Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: win.size(gr.modelData.bytes); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
									}
								}
							}
						}
						Row {
							spacing: 8
							UiButton {
								text: "Clean"; icon: "broom"; kind: "accent"; height: 34; enabled: win.working === "" && !win.busy.junk
								onClicked: { if (win.junk.some(g => win.ticked[g.id] && !g.safe)) win.ask("Delete the selected files?", "Some of the groups you ticked are not safe to remove without looking. This can't be undone.", "Delete", () => win.clean()); else win.clean() }
							}
							UiButton { text: "Rescan"; height: 34; onClicked: win.read("junk") }
						}
					}

					// Storage
					Column {
						id: storage
						visible: win.page === "storage"; width: parent.width; spacing: 12
						Head { text: "Storage" }
						Repeater {
							model: win.status ? win.status.disks : []
							Card {
								required property var modelData
								width: storage.width; height: 82
								Ico { x: 18; y: 20; name: "disk"; size: 22; color: Theme.accent }
								Text { x: 54; y: 16; text: modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.Bold } }
								Text { anchors { right: parent.right; rightMargin: 18 } y: 18; text: win.size(modelData.free) + " free of " + win.size(modelData.total); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
								Bar { x: 54; y: 50; width: parent.width - 72; part: modelData.used / Math.max(1, modelData.total); tint: modelData.free / modelData.total < 0.1 ? "#ff453a" : Theme.accent }
							}
						}
						Head { text: "Large files (100 MB and up)" }
						Loading { on: !!win.busy.large }
						Text { visible: !win.busy.large && win.large.length === 0; text: "No large files in your folders"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						Card {
							visible: win.large.length > 0; height: largeCol.height + 16
							Column {
								id: largeCol
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.large
									ListRow {
										id: lf
										required property var modelData
										Ico { anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 18; color: Theme.text2 }
										Text { x: 30; y: 8; width: parent.width - 260; elide: Text.ElideMiddle; text: lf.modelData.name; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
										Text { x: 30; y: 28; width: parent.width - 260; elide: Text.ElideMiddle; text: lf.modelData.path.replace(Quickshell.env("HOME"), "Home"); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
										Text { anchors { right: acts.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: win.size(lf.modelData.bytes); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
										Row {
											id: acts
											anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
											UiButton { text: "Show"; height: 28; fontSize: 12; onClicked: win.launch(["wacos-app", "files", lf.modelData.path]) }
											UiButton { text: "Move to Trash"; height: 28; fontSize: 12; onClicked: win.ask("Move to the Trash?", lf.modelData.name + " (" + win.size(lf.modelData.bytes) + ")", "Move to Trash", () => win.run(["wacos-fileop", "trash", lf.modelData.path], "Moving…", c => { win.say(c === 0 ? "Moved to the Trash" : "Couldn't move it"); win.read("large") })) }
										}
									}
								}
							}
						}
					}

					// Apps to remove
					Column {
						id: appsPage
						visible: win.page === "apps"; width: parent.width; spacing: 12
						Head { text: "Apps"; note: "Apps that came as packages and can be removed" }
						Loading { on: !!win.busy.apps }
						Card {
							visible: win.apps.length > 0; height: appCol.height + 16
							Column {
								id: appCol
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.apps
									ListRow {
										id: ar
										required property var modelData
										height: 46
										Ico { anchors.verticalCenter: parent.verticalCenter; name: "apps"; size: 18; color: Theme.accent }
										Text { x: 30; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 220; elide: Text.ElideRight; text: ar.modelData.name; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
										Text { anchors { right: rm.left; rightMargin: 12; verticalCenter: parent.verticalCenter } text: ar.modelData.bytes > 0 ? win.size(ar.modelData.bytes) : "Size unknown"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
										UiButton { id: rm; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Uninstall"; height: 28; fontSize: 12; onClicked: win.ask("Uninstall “" + ar.modelData.name + "”?", "The package " + ar.modelData.package + " is removed. Your files and settings stay.", "Uninstall", () => win.run(["pkexec", "/usr/libexec/wacos-admin", "remove-package", ar.modelData.package], "Removing…", c => { win.say(c === 0 ? "Removed " + ar.modelData.name : "Not removed"); win.read("apps") })) }
									}
								}
							}
						}
						Text { visible: !win.busy.apps && win.apps.length === 0; text: "No removable apps found"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					}

					// Security
					Column {
						id: securityPage
						visible: win.page === "security"; width: parent.width; spacing: 12
						Head { text: "Security & Updates" }
						Loading { on: !!win.busy.security }
						Card {
							visible: win.security.length > 0; height: secCol.height + 16
							Column {
								id: secCol
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.security
									ListRow {
										id: sr
										required property var modelData
										Ico { anchors.verticalCenter: parent.verticalCenter; name: sr.modelData.ok ? "check" : "warn"; size: 18; color: sr.modelData.ok ? "#32d74b" : "#ff9f0a" }
										Text { x: 32; anchors.verticalCenter: parent.verticalCenter; text: sr.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.DemiBold } }
										Text { anchors { right: parent.right; rightMargin: sr.modelData.name === "Software updates" && !sr.modelData.ok ? 112 : 0; verticalCenter: parent.verticalCenter } text: sr.modelData.detail; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
										UiButton { visible: sr.modelData.name === "Software updates" && !sr.modelData.ok; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "Update Now"; height: 28; fontSize: 12; onClicked: win.ask("Install the updates now?", "This needs your password and can take several minutes.", "Update", () => win.run(["pkexec", "sh", "-c", "apt-get update && apt-get -y upgrade"], "Updating…", c => { win.say(c === 0 ? "Up to date" : "The update didn't finish"); win.read("security") })) }
									}
								}
							}
						}
						UiButton { text: "Check for updates"; height: 32; onClicked: win.run(["pkexec", "apt-get", "update"], "Checking…", () => win.read("security")) }
					}

					// Game Boost
					Column {
						id: gamePage
						visible: win.page === "game"; width: parent.width; spacing: 14
						Head { text: "Game Boost" }
						Card {
							height: 120
							Ico { x: 24; anchors.verticalCenter: parent.verticalCenter; name: "rocket"; size: 36; color: win.gameOn ? "#32d74b" : Theme.accent }
							Column {
								x: 82; anchors.verticalCenter: parent.verticalCenter; spacing: 4; width: parent.width - 200
								Text { text: win.gameOn ? "Game Boost is on" : "Game Boost is off."; color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.Bold } }
								Text { width: parent.width; wrapMode: Text.WordWrap; text: "Best performance power mode, and free memory before you play. Stop to go back to your usual power mode."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
							}
							UiSwitch { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } on: win.gameOn; onToggled: { gameJob.want = !win.gameOn; win.working = "Working…"; win.start(gameJob, ["game", gameJob.want ? "on" : "off"]); if (gameJob.want) win.start(boostJob, ["boost"]); on = Qt.binding(() => gameJob.running ? gameJob.want : win.gameOn) } }
						}
						Text { width: parent.width; wrapMode: Text.WordWrap; text: "Nothing is closed for you. Use the Processes page to quit apps you don't need."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					}

					// Space Map: folder sizes to click through, read only.
					Column {
						id: mapPage
						visible: win.page === "map"; width: parent.width; spacing: 10
						Head { text: "Space Map"; note: win.mapAt.replace(Quickshell.env("HOME"), "Home") + "  ·  Nothing is changed or deleted here" }
						Row {
							spacing: 8
							UiButton { text: "Back"; icon: "back"; height: 30; enabled: win.mapAt !== "/"; onClicked: { win.mapAt = win.mapAt.replace(/\/[^/]*$/, "") || "/"; win.read("map") } }
							UiButton { text: "Home"; height: 30; onClicked: { win.mapAt = Quickshell.env("HOME"); win.read("map") } }
							Loading { on: !!win.busy.map; anchors.verticalCenter: parent.verticalCenter }
						}
						Card {
							visible: win.map.length > 0; height: mapCol.height + 16
							Column {
								id: mapCol
								x: 8; y: 8; width: parent.width - 16
								Repeater {
									model: win.map
									ListRow {
										id: mr
										required property var modelData
										height: 46
										area.onClicked: if (modelData.dir) { win.mapAt = modelData.path; win.read("map") }
										Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } height: 34; radius: 9; width: Math.max(6, parent.width * mr.modelData.bytes / Math.max(1, win.map[0].bytes)); color: Theme.accent; opacity: 0.18; Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } } }
										Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: mr.modelData.dir ? "folder" : "doc"; size: 16; color: Theme.text }
										Text { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 150; elide: Text.ElideMiddle; text: mr.modelData.name; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
										Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: win.size(mr.modelData.bytes); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
									}
								}
							}
						}
					}
				}
			}

			// ---- Processes (its own list, so thousands of rows stay quick) ----
			Item {
				anchors { left: side.right; right: parent.right; top: parent.top; bottom: parent.bottom; leftMargin: 22; rightMargin: 22; topMargin: 16; bottomMargin: 12 }
				visible: win.page === "processes"
				Head { id: ph; text: "Processes" }
				UiField { anchors { right: seg.left; rightMargin: 10 } y: 0; width: 180; height: 32; icon: "search"; hint: "Search"; onEdited: t => win.procQuery = t }
				UiSeg { id: seg; anchors.right: parent.right; model: ["CPU", "Memory", "Name"]; current: ["cpu", "mem", "name"].indexOf(win.sortBy); fontSize: 11; pad: 10; onPicked: i => win.sortBy = ["cpu", "mem", "name"][i] }
				ListView {
					anchors { fill: parent; topMargin: 46 }
					clip: true; model: win.shownProcs.length; boundsBehavior: Flickable.StopAtBounds
					delegate: ListRow {
						id: pr
						required property int index
						readonly property var p: win.shownProcs[index] || ({ name: "", cpu: 0, mem: 0, mine: false, pid: 0 })
						width: ListView.view.width; height: 40
						Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 320; elide: Text.ElideRight; text: pr.p.name; color: pr.p.mine ? Theme.text : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						Text { x: parent.width - 300; anchors.verticalCenter: parent.verticalCenter; text: pr.p.cpu.toFixed(1) + " %"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						Text { x: parent.width - 220; anchors.verticalCenter: parent.verticalCenter; text: win.size(pr.p.mem); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						Row {
							anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6; visible: pr.p.mine
							UiButton { text: "Quit"; height: 26; fontSize: 11; onClicked: { const id = pr.p.pid, n = pr.p.name; win.ask("Quit “" + n + "”?", "It is asked to close and can save first (PID " + id + ").", "Quit", () => win.launch(["kill", String(id)])) } }
							UiButton { text: "Force Quit"; height: 26; fontSize: 11; onClicked: { const id = pr.p.pid, n = pr.p.name; win.ask("Force Quit “" + n + "”?", "It is closed at once (PID " + id + "). Unsaved work is lost.", "Force Quit", () => win.launch(["kill", "-9", String(id)])) } }
						}
					}
				}
			}

			// A note at the bottom for what is happening or just happened.
			Rectangle {
				anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: scroller.horizontalCenter }
				height: 38; radius: 19; width: note.width + (win.working !== "" ? 52 : 30)
				color: Theme.dark ? Qt.rgba(0.2, 0.205, 0.23, 0.97) : Qt.rgba(1, 1, 1, 0.97); border { width: 1; color: Theme.line }
				opacity: win.working !== "" || win.flash !== "" ? 1 : 0; visible: opacity > 0.01
				Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Spinner { x: 14; anchors.verticalCenter: parent.verticalCenter; visible: win.working !== "" }
				Text { id: note; x: win.working !== "" ? 38 : 15; anchors.verticalCenter: parent.verticalCenter; text: win.working !== "" ? win.working : win.flash; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold } }
			}

			UiSheet {
				id: confirm
				property string head: ""
				property string text: ""
				property string label: "OK"
				property var then: null
				cardWidth: 420; cardHeight: 180
				Text { x: 20; y: 18; width: parent.width - 40; wrapMode: Text.WordWrap; text: confirm.head; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 66; width: parent.width - 40; wrapMode: Text.WordWrap; text: confirm.text; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: confirm.close() }
					UiButton { text: confirm.label; kind: "tint"; tint: "#ff453a"; onClicked: { const f = confirm.then; confirm.close(); if (f) f() } }
				}
			}
		}
	}
}
