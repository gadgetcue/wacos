//@ pragma UseQApplication
//@ pragma AppId org.wacos.VoiceMemos
import "lib/Paths.js" as Paths
import Quickshell
import Quickshell.Io
import QtQuick
import QtMultimedia

// Voice Memos: record, play (speed, skip silence), trim, replace, resume, enhance, transcribe, folders,
// favourites and Recently Deleted. Recordings are WAV files in Documents/Voice Memos; the sound work is
// done by /usr/bin/wacos-memo.
ShellRoot {
	AppWindow {
		id: win
		title: "Voice Memos"
		implicitWidth: 1000
		implicitHeight: 640
		minimumSize: Qt.size(760, 460)

		AppStore { id: db; name: "voicememos" }
		readonly property string folder: Quickshell.env("HOME") + "/Documents/Voice Memos"
		// One entry per recording: { id, file, name, made, dur, fav, group, gone, text, enhanced }
		readonly property var memos: db.items || []
		readonly property var folders: (db.extra || {}).folders || []
		property string view: "all"        // all, fav, deleted, f:<folder>
		property string current: ""
		readonly property var memo: memos.find(m => m.id === current) || null
		readonly property var shown: memos.filter(m => view === "deleted" ? m.gone > 0 : !m.gone && (view === "all" || (view === "fav" && m.fav) || (view.startsWith("f:") && m.group === view.slice(2)))).sort((a, b) => b.made - a.made)
		property var wave: null             // { duration, peaks, quiet } of the current recording
		property bool trimming: false
		property real trimA: 0
		property real trimB: 1
		property real speed: 1
		property bool skipSilence: false
		property string busy: ""
		property string flash: ""
		function say(t) { flash = t; flashOff.restart() }
		Timer { id: flashOff; interval: 3200; onTriggered: win.flash = "" }

		function put(id, change) { db.items = memos.map(m => m.id === id ? Object.assign({}, m, change) : m); db.save() }
		function fileOf(m) { return m.enhanced ? m.file.replace(/\.wav$/, ".enhanced.wav") : m.file }
		function clock(s, tenths) { s = Math.max(0, s); const m = Math.floor(s / 60), r = s - m * 60; return m + ":" + (tenths ? r.toFixed(1).padStart(4, "0") : String(Math.floor(r)).padStart(2, "0")) }
		function stamp(ms) { const d = new Date(ms), today = new Date(); return d.toDateString() === today.toDateString() ? Qt.formatTime(d, "h:mm AP") : d.toLocaleDateString(Qt.locale(), "d MMM yyyy") }

		Process {
			id: helper
			property var then: null
			stdout: StdioCollector { id: helperOut }
			onExited: code => { const f = then; then = null; win.busy = ""; if (f) f(code, helperOut.text) }
		}
		function run(cmd, note, then) { if (helper.running) return; busy = note || ""; helper.then = then; helper.command = cmd; helper.running = true }
		Process { id: spawn }
		function launch(cmd) { spawn.command = cmd; spawn.startDetached() }

		// The shape of the sound, read again whenever the recording or its file changes.
		Process {
			id: peaker
			property string forId: ""
			property bool again: false
			onExited: if (again) { again = false; Qt.callLater(win.readWave) }
			stdout: StdioCollector {
				onStreamFinished: {
					try {
						const w = JSON.parse(text)
						if (peaker.forId === win.current) { win.wave = w; if (win.memo && Math.abs((win.memo.dur || 0) - w.duration) > 0.05) win.put(win.current, { dur: w.duration }) }
					} catch (e) {}
				}
			}
		}
		// While one is being read, the next waits: a running Process keeps its command, and its answer is for the old one.
		function readWave() { if (!memo) { wave = null; return } if (peaker.running) { peaker.again = true; return } peaker.forId = current; peaker.command = ["wacos-memo", "peaks", fileOf(memo), "150"]; peaker.running = true }
		onCurrentChanged: { player.stop(); trimming = false; wave = null; Qt.callLater(readWave) }

		// ---- Recording ----
		property bool recording: false
		property bool paused: false
		property var levels: []
		property real recTime: 0
		property string recId: ""
		property bool recNew: false
		Process {
			id: recorder
			stdinEnabled: true
			stdout: SplitParser {
				onRead: line => {
					const p = line.split(" ")
					win.recTime = parseFloat(p[1])
					const l = win.levels.slice(-119); l.push(parseFloat(p[0])); win.levels = l
				}
			}
			onExited: code => {
				win.recording = false; win.paused = false
				if (code !== 0) {       // no microphone: leave no empty entry behind
					win.say("Couldn't record")
					if (win.recNew) { db.items = win.memos.filter(m => m.id !== win.recId); db.save(); win.current = win.shown.length > 0 ? win.shown[0].id : "" }
					else win.readWave()
					return
				}
				if (win.recId !== "") { win.put(win.recId, { enhanced: false, text: "" }); win.current = win.recId; win.readWave() }
			}
		}
		// at < 0: a new recording; otherwise record over the chosen one from that time (its end = resume).
		function record(at) {
			if (recording) return
			player.stop(); trimming = false
			let id = current
			if (at < 0) {
				const now = new Date()
				id = "m" + now.getTime()
				let n = 1; while (memos.some(m => m.name === "New Recording" + (n > 1 ? " " + n : ""))) n++
				const m = { id: id, file: folder + "/" + Qt.formatDateTime(now, "yyyyMMdd HHmmss") + ".wav", name: "New Recording" + (n > 1 ? " " + n : ""), made: now.getTime(), dur: 0, fav: false, group: view.startsWith("f:") ? view.slice(2) : "", gone: 0, text: "", enhanced: false }
				db.items = memos.concat([m]); db.save()
				if (view === "deleted" || view === "fav") view = "all"
			}
			const m = memos.find(x => x.id === id); if (!m) return
			recId = id; recNew = at < 0; levels = []; recTime = Math.max(0, at); paused = false; recording = true
			if (at < 0) current = id
			recorder.command = ["wacos-memo", "record", m.file].concat(at >= 0 ? ["--at", String(at)] : [])
			recorder.running = true
		}
		function pauseRecording() { recorder.write("p\n"); paused = !paused }
		function finishRecording() { recorder.write("q\n") }

		function remove(m) {
			if (m.gone) { launch(["rm", "-f", "--", m.file, m.file.replace(/\.wav$/, ".enhanced.wav")]); db.items = memos.filter(x => x.id !== m.id); db.save() }
			else put(m.id, { gone: Date.now() })
			if (current === m.id) current = ""
		}
		function duplicate(m) {
			const id = "m" + Date.now(), file = m.file.replace(/\.wav$/, " copy " + id.slice(-5) + ".wav")
			run(["cp", "--", fileOf(m), file], "Duplicating…", c => { if (c === 0) { db.items = memos.concat([Object.assign({}, m, { id: id, file: file, name: m.name + " copy", made: Date.now(), enhanced: false })]); db.save(); current = id } })
		}
		function enhance() {
			const m = memo; if (!m) return
			if (m.enhanced) { put(m.id, { enhanced: false }); readWave(); return }
			run(["wacos-memo", "enhance", m.file, m.file.replace(/\.wav$/, ".enhanced.wav")], "Enhancing…", c => { if (c === 0) { put(m.id, { enhanced: true }); readWave() } else say("That didn't work") })
		}
		function transcribe() {
			const m = memo; if (!m) return
			run(["wacos-memo", "transcribe", fileOf(m)], "Transcribing…", (c, out) => {
				if (c === 3) say("Transcripts need the speech model, which is not installed")
				else if (c !== 0) say("That didn't work")
				else put(m.id, { text: out.trim() === "" ? "No speech was heard." : out.trim() })
			})
		}
		function applyTrim(how) {
			const m = memo, d = wave ? wave.duration : 0; if (!m || d <= 0) return
			run(["wacos-memo", "trim", m.file, String(trimA * d), String(trimB * d), how], "Trimming…", c => { trimming = false; if (c === 0) { put(m.id, { enhanced: false, text: "" }); readWave() } else say("That didn't work") })
		}
		function menuFor(m) {
			if (m.gone) return [["Recover", () => put(m.id, { gone: 0 })], ["Delete Permanently", () => remove(m)]]
			const l = [[m.fav ? "Remove from Favorites" : "Favorite", () => put(m.id, { fav: !m.fav })], ["Rename", () => { current = m.id; title.forceActiveFocus(); title.selectAll() }], ["Duplicate", () => duplicate(m)], ["Save a Copy…", () => files.save(m.name, ["wav"], p => launch(["cp", "--", fileOf(m), p]))], null]
			for (const f of folders) if (f !== m.group) l.push(["Move to " + f, () => put(m.id, { group: f })])
			if (m.group !== "") l.push(["Move to All Recordings", () => put(m.id, { group: "" })])
			l.push(["New Folder…", () => { folderSheet.forId = m.id; folderSheet.open = true }])
			l.push(null); l.push(["Delete", () => remove(m)])
			return l
		}

		Component.onCompleted: Qt.callLater(() => {
			// Recordings deleted more than 30 days ago go for good.
			const old = memos.filter(m => m.gone && m.gone < Date.now() - 30 * 86400000)
			for (const m of old) remove(m)
			if (shown.length > 0) current = shown[0].id
		})

		MediaPlayer {
			id: player
			source: win.memo && !(win.recording && win.recId === win.current) ? Paths.url(win.fileOf(win.memo)) : ""
			audioOutput: AudioOutput {}
			playbackRate: win.speed
			onPositionChanged: {
				if (!win.wave) return
				const t = position / 1000
				if (win.skipSilence) for (const q of win.wave.quiet) if (t >= q[0] && t < q[1] - 0.05) { position = q[1] * 1000; break }
			}
		}
		readonly property real playhead: wave && wave.duration > 0 ? Math.min(1, player.position / 1000 / wave.duration) : 0

		Item {
			id: root
			anchors.fill: parent
			focus: true
			Keys.onPressed: e => {
				if (e.key === Qt.Key_Space && !win.recording && win.memo) { if (player.playbackState === MediaPlayer.PlayingState) player.pause(); else player.play(); e.accepted = true }
				else if (e.key === Qt.Key_Delete && win.memo && !win.recording) { win.remove(win.memo); e.accepted = true }
				else if (e.key === Qt.Key_Escape) win.trimming = false
			}
			Shortcut { sequence: "Ctrl+N"; onActivated: win.record(-1) }
			Shortcut { sequence: "Ctrl+D"; enabled: !!win.memo; onActivated: win.duplicate(win.memo) }
			Shortcut { sequence: "Ctrl+T"; enabled: !!win.memo; onActivated: win.trimming = !win.trimming }

			// ---- Sidebar ----
			Item {
				id: side
				width: 224; height: parent.height
				SidePanel {}
				component Place: SideRow {
					id: sr
					property string key: ""
					property var extra2: null
					selected: key !== "" && win.view === key
					onClicked: e => { if (e.button === Qt.RightButton && sr.extra2) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, sr.extra2) } else if (sr.key !== "") { win.view = sr.key; if (!win.recording) win.current = win.shown.length > 0 ? win.shown[0].id : "" } }
				}
				Flickable {
					anchors { fill: parent; topMargin: 48; bottomMargin: 10 }
					contentHeight: sideCol.height; clip: true; boundsBehavior: Flickable.StopAtBounds
					Column {
						id: sideCol
						width: parent.width
						Place { icon: "wave"; tint: "#ff453a"; label: "All Recordings"; key: "all"; note: win.memos.filter(m => !m.gone).length || "" }
						Place { icon: "heart"; tint: "#ff375f"; label: "Favorites"; key: "fav"; note: win.memos.filter(m => !m.gone && m.fav).length || "" }
						Place { icon: "trash"; label: "Recently Deleted"; key: "deleted"; note: win.memos.filter(m => m.gone).length || "" }
						SideHead { text: "My Folders" }
						Repeater {
							model: win.folders
							Place {
								required property string modelData
								icon: "folder"; tint: "#0a84ff"; label: modelData; key: "f:" + modelData; note: win.memos.filter(m => !m.gone && m.group === modelData).length || ""
								extra2: [["Delete Folder", () => { db.items = win.memos.map(m => m.group === modelData ? Object.assign({}, m, { group: "" }) : m); db.extra = { folders: win.folders.filter(f => f !== modelData) }; db.save(); if (win.view === key) win.view = "all" }]]
							}
						}
						Place { icon: "plus"; label: "New Folder…"; onClicked: { folderSheet.forId = ""; folderSheet.open = true } }
					}
				}
			}

			// ---- List of recordings, with the record button under it ----
			Item {
				id: listPane
				x: side.width; width: 290; height: parent.height
				Text { x: 16; y: 16; text: win.view === "all" ? "All Recordings" : win.view === "fav" ? "Favorites" : win.view === "deleted" ? "Recently Deleted" : win.view.slice(2); color: Theme.text; font { family: Theme.font; pixelSize: 17; weight: Font.ExtraBold } }
				ListView {
					id: list
					anchors { fill: parent; topMargin: 50; bottomMargin: 104; leftMargin: 8; rightMargin: 8 }
					clip: true; spacing: 2; model: win.shown; boundsBehavior: Flickable.StopAtBounds
					add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.normal } NumberAnimation { property: "y"; from: -20; duration: Theme.normal; easing.type: Easing.OutCubic } }
					displaced: Transition { NumberAnimation { property: "y"; duration: Theme.normal; easing.type: Easing.OutCubic } }
					delegate: Rectangle {
						id: row
						required property var modelData
						readonly property bool on: modelData.id === win.current
						width: list.width; height: 56; radius: 10
						color: on ? Theme.accent : rm.containsMouse ? Theme.fill : "transparent"
						Behavior on color { ColorAnimation { duration: Theme.fast } }
						Text { x: 12; y: 9; width: parent.width - 44; text: row.modelData.name; elide: Text.ElideRight; color: row.on ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
						Text { x: 12; y: 30; text: win.stamp(row.modelData.made) + (row.modelData.group ? "  ·  " + row.modelData.group : ""); color: row.on ? Qt.rgba(1, 1, 1, 0.8) : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Text { anchors { right: parent.right; rightMargin: 12 } y: 30; text: win.recording && win.recId === row.modelData.id ? win.clock(win.recTime) : win.clock(row.modelData.dur || 0); color: row.on ? Qt.rgba(1, 1, 1, 0.8) : Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Ico { visible: row.modelData.fav; anchors { right: parent.right; rightMargin: 12 } y: 10; name: "heart"; filled: true; size: 12; color: row.on ? "#ffffff" : "#ff375f" }
						MouseArea {
							id: rm; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
							onClicked: e => { if (win.recording) return; win.current = row.modelData.id; root.forceActiveFocus(); if (e.button === Qt.RightButton) { const at = mapToItem(root, e.x, e.y); menu.popup(at.x, at.y, win.menuFor(row.modelData)) } }
						}
					}
				}
				Text { anchors.centerIn: list; visible: win.shown.length === 0; horizontalAlignment: Text.AlignHCenter; text: win.view === "deleted" ? "No recordings" : "No recordings\nPress the red button to record."; color: Theme.text2; lineHeight: 1.3; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				// The record button: a red disc in a ring that turns into a square while recording.
				Item {
					anchors { bottom: parent.bottom; bottomMargin: 22; horizontalCenter: parent.horizontalCenter }
					width: 64; height: 64
					opacity: win.view === "deleted" ? 0.35 : 1
					Rectangle { anchors.fill: parent; radius: 32; color: "transparent"; border { width: 3; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.35) } }
					Rectangle {
						anchors.centerIn: parent
						width: win.recording ? 24 : 50; height: width; radius: win.recording ? 6 : 25
						color: "#ff3b30"; scale: recm.pressed ? 0.9 : 1
						Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
						Behavior on radius { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
						Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
					}
					MouseArea { id: recm; anchors.fill: parent; enabled: win.view !== "deleted"; onClicked: { if (win.recording) win.finishRecording(); else win.record(-1) } }
				}
				Rectangle { anchors.right: parent.right; y: 12; width: 1; height: parent.height - 24; color: win.sep }
			}

			// ---- Detail ----
			Item {
				id: detail
				anchors { left: listPane.right; right: parent.right; top: parent.top; bottom: parent.bottom }
				Row {
					anchors { right: parent.right; rightMargin: 12 } y: 8; spacing: 8
					visible: !!win.memo && !win.recording
					Text { anchors.verticalCenter: parent.verticalCenter; text: win.flash !== "" ? win.flash : win.busy; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					UiGroup {
						UiTool { icon: "heart"; on: !!win.memo && win.memo.fav; onClicked: win.put(win.current, { fav: !win.memo.fav }) }
						UiTool { icon: "share"; onClicked: files.save(win.memo.name, ["wav"], p => win.launch(["cp", "--", win.fileOf(win.memo), p])) }
						UiTool { icon: "trash"; onClicked: win.remove(win.memo) }
						UiTool { icon: "dots"; onClicked: { const at = mapToItem(root, 0, height + 6); menu.popup(at.x - 150, at.y, win.menuFor(win.memo)) } }
					}
				}
				Text { anchors.centerIn: parent; visible: !win.memo && !win.recording; text: win.flash !== "" ? win.flash : "Select a recording"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }

				Column {
					visible: !!win.memo || win.recording
					anchors { left: parent.left; right: parent.right; margins: 28; verticalCenter: parent.verticalCenter; verticalCenterOffset: -6 }
					spacing: 6
					TextInput {
						id: title
						width: parent.width; horizontalAlignment: TextInput.AlignHCenter
						text: win.memo ? win.memo.name : ""
						readOnly: win.recording || (!!win.memo && win.memo.gone > 0)
						color: Theme.text; selectionColor: Theme.accent; selectByMouse: true; clip: true
						font { family: Theme.font; pixelSize: 22; weight: Font.ExtraBold }
						onEditingFinished: { if (win.memo && text.trim() !== "" && text !== win.memo.name) win.put(win.current, { name: text.trim() }); root.forceActiveFocus() }
						Keys.onEscapePressed: { text = win.memo.name; root.forceActiveFocus() }
					}
					Text { anchors.horizontalCenter: parent.horizontalCenter; text: !win.memo ? "" : win.memo.gone ? "This recording is in Recently Deleted." : new Date(win.memo.made).toLocaleString(Qt.locale(), "d MMMM yyyy  h:mm AP") + (win.memo.enhanced ? "  (enhanced)" : ""); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Item { width: 1; height: 18 }

					// The sound: live bars while recording, the whole shape otherwise.
					Item {
						id: scope
						width: parent.width; height: 150
						readonly property int count: win.recording ? 120 : 150
						readonly property real pitch: width / count
						Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: win.sep }
						Repeater {
							model: scope.count
							Rectangle {
								required property int index
								readonly property real v: win.recording ? (win.levels[index - (120 - win.levels.length)] || 0) : win.wave ? win.wave.peaks[index] : 0
								readonly property real part: (index + 0.5) / scope.count
								x: index * scope.pitch + scope.pitch * 0.2; width: Math.max(1.5, scope.pitch * 0.6); radius: width / 2
								height: Math.max(3, Math.pow(v, 0.7) * scope.height * 0.95)
								anchors.verticalCenter: parent.verticalCenter
								color: win.recording ? "#ff453a" : win.trimming ? (part >= win.trimA && part <= win.trimB ? "#ffd60a" : Theme.fillStrong) : part <= win.playhead ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(0, 0, 0, 0.3))
								Behavior on height { NumberAnimation { duration: win.recording ? 90 : Theme.slow; easing.type: Easing.OutCubic } }
							}
						}
						// Playhead
						Rectangle { visible: !win.recording && !win.trimming && !!win.wave; x: win.playhead * scope.width - 1; width: 2; height: parent.height; radius: 1; color: Theme.accent }
						MouseArea {
							anchors.fill: parent; enabled: !win.recording && !win.trimming && !!win.wave
							function seek(e) { player.position = Math.max(0, Math.min(1, e.x / width)) * win.wave.duration * 1000 }
							onPressed: e => seek(e)
							onPositionChanged: e => seek(e)
						}
						// Trim handles
						Repeater {
							model: win.trimming ? 2 : 0
							Rectangle {
								id: grip
								required property int index
								x: (index === 0 ? win.trimA : win.trimB) * scope.width - 3; width: 6; height: scope.height; radius: 3; color: "#ffd60a"
								Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -5; width: 14; height: 14; radius: 7; color: "#ffd60a" }
								MouseArea {
									anchors { fill: parent; margins: -10 } cursorShape: Qt.SizeHorCursor
									onPositionChanged: e => {
										const p = Math.max(0, Math.min(1, mapToItem(scope, e.x, e.y).x / scope.width))
										if (grip.index === 0) win.trimA = Math.min(p, win.trimB - 0.02); else win.trimB = Math.max(p, win.trimA + 0.02)
									}
								}
							}
						}
					}
					Item {
						width: parent.width; height: 20
						Text { text: win.recording ? "" : win.trimming && win.wave ? win.clock(win.trimA * win.wave.duration, true) : win.clock(player.position / 1000); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
						Text { anchors.right: parent.right; text: win.recording ? "" : win.trimming && win.wave ? win.clock(win.trimB * win.wave.duration, true) : win.clock(win.wave ? win.wave.duration : (win.memo ? win.memo.dur : 0)); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
					}

					// Time while recording
					Text { visible: win.recording; anchors.horizontalCenter: parent.horizontalCenter; text: win.clock(win.recTime, true); color: Theme.text; font { family: Theme.font; pixelSize: 34; weight: Font.Light; features: { "tnum": 1 } } }
					Row {
						visible: win.recording; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10; topPadding: 8
						UiButton { text: win.paused ? "Resume" : "Pause"; icon: win.paused ? "mic" : "pause"; onClicked: win.pauseRecording() }
						UiButton { text: "Done"; kind: "accent"; onClicked: win.finishRecording() }
					}

					// Playback
					Row {
						visible: !win.recording && !win.trimming && !!win.memo; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
						UiButton { round: true; kind: "ghost"; icon: "skipback"; height: 40; anchors.verticalCenter: parent.verticalCenter; onClicked: player.position = Math.max(0, player.position - 15000) }
						Rectangle {
							width: 56; height: 56; radius: 28; color: Theme.fillStrong; scale: pm.pressed ? 0.92 : 1
							Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
							Ico { anchors.centerIn: parent; name: player.playbackState === MediaPlayer.PlayingState ? "pausefill" : "playfill"; filled: true; size: 24 }
							MouseArea { id: pm; anchors.fill: parent; onClicked: { if (player.playbackState === MediaPlayer.PlayingState) player.pause(); else player.play() } }
						}
						UiButton { round: true; kind: "ghost"; icon: "skipfwd"; height: 40; anchors.verticalCenter: parent.verticalCenter; onClicked: player.position = Math.min(player.duration, player.position + 15000) }
					}
					Item { width: 1; height: 8 }
					Flow {
						visible: !win.recording && !win.trimming && !!win.memo && !win.memo.gone
						width: Math.min(parent.width, 470); anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
						UiButton {
							text: "Speed " + win.speed + "×"; icon: "gauge"; fontSize: 12; height: 30; kind: win.speed !== 1 ? "tint" : "plain"
							onClicked: { const at = mapToItem(root, 0, height + 4); menu.popup(at.x, at.y, [0.5, 0.75, 1, 1.25, 1.5, 2].map(s => [s + "×", () => win.speed = s, win.speed === s])) }
						}
						UiButton { text: "Skip Silence"; fontSize: 12; height: 30; kind: win.skipSilence ? "tint" : "plain"; onClicked: win.skipSilence = !win.skipSilence }
						UiButton { text: "Enhance"; icon: "wand"; fontSize: 12; height: 30; kind: win.memo && win.memo.enhanced ? "tint" : "plain"; onClicked: win.enhance() }
						UiButton { text: "Trim"; icon: "scissors"; fontSize: 12; height: 30; onClicked: { player.pause(); win.trimA = 0.1; win.trimB = 0.9; win.trimming = true } }
						UiButton { text: "Replace"; icon: "mic"; fontSize: 12; height: 30; onClicked: win.record(player.position / 1000) }
						UiButton { text: "Resume"; icon: "mic"; fontSize: 12; height: 30; onClicked: win.record(win.wave ? win.wave.duration : win.memo.dur) }
						UiButton { text: "Transcript"; icon: "text"; fontSize: 12; height: 30; onClicked: win.transcribe() }
					}
					Row {
						visible: win.memo && win.memo.gone > 0 && !win.recording; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
						UiButton { text: "Recover"; onClicked: win.put(win.current, { gone: 0 }) }
						UiButton { text: "Delete Permanently"; kind: "tint"; tint: "#ff453a"; onClicked: win.remove(win.memo) }
					}
					// Trim
					Text { visible: win.trimming; anchors.horizontalCenter: parent.horizontalCenter; text: "Drag the yellow handles, then keep or delete what is between them."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					Row {
						visible: win.trimming; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8; topPadding: 6
						UiButton { text: "Cancel"; onClicked: win.trimming = false }
						UiButton { text: "Delete"; kind: "tint"; tint: "#ff453a"; onClicked: win.applyTrim("cut") }
						UiButton { text: "Trim"; kind: "accent"; onClicked: win.applyTrim("keep") }
					}
					// Transcript
					Rectangle {
						visible: !!win.memo && !!win.memo.text && !win.recording && !win.trimming
						width: parent.width; height: Math.min(120, words.implicitHeight + 40); radius: 20; color: win.card
						Text { x: 16; y: 10; text: "Transcript"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
						Flickable {
							anchors { fill: parent; margins: 16; topMargin: 28 } clip: true; contentHeight: words.implicitHeight
							TextEdit { id: words; width: parent.width; readOnly: true; selectByMouse: true; wrapMode: TextEdit.WordWrap; text: win.memo ? win.memo.text || "" : ""; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
						}
					}
				}
			}

			UiMenu { id: menu }
			UiFilePanel { id: files }
			UiSheet {
				id: folderSheet
				property string forId: ""
				cardWidth: 340; cardHeight: 170
				onOpenChanged: if (open) { folderName.text = ""; folderName.input.forceActiveFocus() }
				function make() {
					const n = folderName.text.trim(); if (n === "" || win.folders.indexOf(n) >= 0) return
					db.extra = { folders: win.folders.concat([n]) }
					if (forId !== "") win.put(forId, { group: n }); else db.save()
					close()
				}
				Text { x: 20; y: 18; text: "New Folder"; color: Theme.text; font { family: Theme.font; pixelSize: 15; weight: Font.Bold } }
				Text { x: 20; y: 44; text: "Name this folder."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				UiField { id: folderName; x: 20; y: 70; width: parent.width - 40; hint: "Folder name"; onAccepted: folderSheet.make() }
				Row {
					anchors { right: parent.right; bottom: parent.bottom; margins: 16 } spacing: 8
					UiButton { text: "Cancel"; onClicked: folderSheet.close() }
					UiButton { text: "Create"; kind: "accent"; enabled: folderName.text.trim() !== ""; onClicked: folderSheet.make() }
				}
			}
		}
	}
}
