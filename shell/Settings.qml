import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "controls"
import "settings"
import "lib/SettingsPages.js" as Pages

// System Settings, after macOS 27 with MacDock's measurements: sections on the left, the chosen page on the right.
// The pages are described in lib/SettingsPages.js; their hand-made parts and the shared rows and cards are in settings/.
LazyLoader {
	active: Shell.settingsOpen

	AppWindow {
		id: win
		title: Pages.title(page) || "System Settings"   // Apple: the title names the pane on show
		implicitWidth: 990
		implicitHeight: 680
		minimumSize: Qt.size(760, 480)
		quitOnClose: false
		onShut: Shell.settingsOpen = false

		property string page: Shell.settingsPage || Prefs.opt("settings-last", "general")   // opens where it was left
		property string query: ""
		readonly property int sideIcon: Prefs.opt("side-icon", 22)
		readonly property string rootPage: Pages.rootOf(page)      // a page inside General lights up General
		// Back and forward, as in a browser.
		property var hist: [page]
		property int histAt: 0
		property int dir: 0          // 1 into a sub-page, -1 back out of it, 0 another section
		property string find: ""     // row a search result leads to
		function go(id, into) {
			if (id === page) return
			hist = hist.slice(0, histAt + 1).concat([id]); histAt = hist.length - 1
			dir = into ? 1 : 0
			page = id
		}
		function step(by) {
			const at = histAt + by
			if (at < 0 || at >= hist.length) return
			histAt = at; dir = by; page = hist[at]
		}
		function reveal(id, label) {
			find = label
			if (id === page) stage.swap(); else go(id)
			search.text = ""
			find = ""
		}
		onPageChanged: {
			Shell.settingsPage = page; Prefs.setOpt("settings-last", page)
			if (hist[histAt] !== page) { hist = hist.slice(0, histAt + 1).concat([page]); histAt = hist.length - 1 }
			stage.swap()
		}
		Connections { target: Shell; function onSettingsPageChanged() { if (Shell.settingsPage && Shell.settingsPage !== win.page) win.go(Shell.settingsPage) } }
		// Actions a row's button can ask for by name.
		function act(name) {
			if (name === "lock") Shell.locked = true
			else if (name === "launchpad") Shell.toggle("launchpad")
			else if (name === "importFont") filePanel.open(["ttf", "otf"], path => Shell.run(["sh", "-c", "mkdir -p \"$HOME/.local/share/fonts\" && cp -- \"$1\" \"$HOME/.local/share/fonts/\" && fc-cache -f", "sh", path]))
			else if (name === "resetControlCentre") Prefs.setOpt("cc-layout", null)
			else if (name === "resetSettings") { Prefs.opts = ({}); Shell.run(["wacos-setting", "restore"]) }
			else if (name === "clearRecents") Shell.run(["sh", "-c", "rm -f \"$HOME/.local/share/recently-used.xbel\"; wacos-fileop view Recents links"])
		}
		// ---------- facts gathered once ----------
		property var facts: ({})
		Process {
			running: true
			command: ["sh", "-c", ". /etc/os-release; echo \"os=$PRETTY_NAME\"; echo \"kernel=$(uname -r)\"; echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ //')\"; echo \"cores=$(nproc)\"; echo \"mem=$(awk '/MemTotal/ {printf \"%.1f GB\", $2/1048576}' /proc/meminfo)\"; echo \"disk=$(df -h --output=avail,size / | tail -1 | awk '{print $1\" free of \"$2}')\"; echo \"host=$(hostname)\"; echo \"gpu=$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -1 | cut -d: -f3- | sed 's/^ //')\"; echo \"darling=$(cat /opt/darling/VERSION 2>/dev/null)\"; echo \"wine=$(wine --version 2>/dev/null)\"; echo \"waydroid=$(waydroid --version 2>/dev/null)\"; echo \"waydroidInit=$([ -f /var/lib/waydroid/waydroid.cfg ] && echo yes || echo no)\"; echo \"ip=$(hostname -I 2>/dev/null | awk '{print $1}')\""]
			stdout: StdioCollector {
				onStreamFinished: {
					const f = {}
					for (const line of text.split("\n")) {
						const i = line.indexOf("=")
						if (i > 0) f[line.slice(0, i)] = line.slice(i + 1)
					}
					win.facts = f
				}
			}
		}
		property real brightness: 1
		Process {
			running: true
			command: ["sh", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d %"]
			stdout: StdioCollector { onStreamFinished: { const v = parseInt(text); if (!isNaN(v)) win.brightness = v / 100 } }
		}
		PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }


		// ---------- backdrops ----------
		Rectangle { visible: SetUi.golden; width: SetUi.sideW; height: parent.height; color: SetUi.side }
		Rectangle { x: SetUi.golden ? SetUi.sideW : 0; width: parent.width - x; height: parent.height; color: SetUi.content }
		Rectangle { visible: SetUi.golden; x: SetUi.sideW; width: parent.width - x; height: SetUi.topH; color: SetUi.bar }
		Rectangle { visible: SetUi.golden; x: SetUi.sideW; width: 1; height: parent.height; color: SetUi.divider }
		Rectangle { visible: SetUi.golden; x: SetUi.sideW + 1; y: SetUi.topH - 1; width: parent.width - x; height: 1; color: SetUi.divider; opacity: stage.scrolled ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fast } } }
		Rectangle {   // the floating panel of the macOS 26 look
			visible: !SetUi.golden
			x: 8; y: 8; width: SetUi.sideW - 16; height: parent.height - 16; radius: 14
			color: Theme.dark ? Qt.rgba(1, 1, 1, 0.045) : Qt.rgba(1, 1, 1, 0.6)
			border { width: 1; color: Theme.dark ? "#4e4e52" : "#d6d6dc" }
		}

		// ---------- sidebar ----------
		Item {
			id: sidebar
			width: SetUi.sideW; height: parent.height
			readonly property int inset: SetUi.golden ? 0 : 8
			Rectangle {
				id: field
				x: 10 + sidebar.inset; y: SetUi.topH + 2; width: parent.width - 2 * x; height: 34; radius: 17
				color: SetUi.searchFill
				border { width: search.activeFocus ? 2 : 1; color: search.activeFocus ? Qt.alpha(Theme.accent, 0.8) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.07)) }
				Ico { id: sIco; name: "search"; size: 16; stroke: 2; color: SetUi.dim; x: 11; anchors.verticalCenter: parent.verticalCenter }
				TextInput {
					id: search
					anchors { left: sIco.right; leftMargin: 7; right: clear.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
					color: SetUi.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 14 }
					selectionColor: Theme.highlight; selectedTextColor: SetUi.text
					clip: true; selectByMouse: true
					onTextChanged: win.query = text.trim()
					Keys.onEscapePressed: { text = ""; focus = false }
					Text { visible: !parent.text; text: "Search"; color: SetUi.dim; font: parent.font }
				}
				Rectangle {
					id: clear
					visible: search.text.length > 0
					anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
					width: 16; height: 16; radius: 8; color: SetUi.chevron
					Ico { anchors.centerIn: parent; name: "x"; size: 9; stroke: 3.6; color: Theme.dark ? "#1d1d1d" : "#ffffff" }
					MouseArea { anchors { fill: parent; margins: -5 } onClicked: search.text = "" }
				}
			}
			Flickable {
				id: sideView
				anchors { top: field.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 10 + sidebar.inset; leftMargin: sidebar.inset; rightMargin: sidebar.inset }
				contentHeight: list.implicitHeight + 8
				clip: true
				boundsBehavior: Flickable.DragOverBounds
				Column {
					id: list
					width: parent.width
					// Signed-in person: opens Users & Groups.
					Item {
						width: parent.width; height: 64
						visible: win.query === ""
						Rectangle { x: 10; y: 1; width: parent.width - 20; height: 62; radius: 9; color: win.page === "users" ? Theme.accent : SetUi.hover; visible: pma.containsMouse && win.page !== "users" }
						Avatar { x: 16; y: 11; size: 42 }
						Text { x: 68; y: 14; width: parent.width - 80; elide: Text.ElideRight; text: Shell.displayName; color: SetUi.text; font { family: Theme.font; pixelSize: 15; weight: Font.ExtraBold } }
						Text { x: 68; y: 35; width: parent.width - 80; elide: Text.ElideRight; text: "Local account"; color: SetUi.dim; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						MouseArea { id: pma; anchors.fill: parent; hoverEnabled: true; onClicked: win.go("users") }
					}
					Repeater {
						model: {
							if (win.query === "") return Pages.sidebar
							const roots = Pages.search(win.query).map(h => Pages.rootOf(h.page))
							return Pages.sidebar.filter(s => roots.indexOf(s.id) >= 0)
						}
						Item {
							id: entry
							required property var modelData
							required property int index
							readonly property bool on: win.rootPage === modelData.id && win.query === ""
							readonly property bool gap: win.query === "" && index > 0 && Pages.sidebar[index - 1].group !== modelData.group
							// The chosen section is always in view.
							onOnChanged: if (on) Qt.callLater(show)
							Component.onCompleted: if (on) Qt.callLater(show)
							function show() { if (y < sideView.contentY) sideView.contentY = y; else if (y + height > sideView.contentY + sideView.height) sideView.contentY = Math.min(sideView.contentHeight - sideView.height, y + height + 60 - sideView.height) }
							width: list.width
							height: SetUi.sideRow + (win.sideIcon - 22) + (gap ? 14 : 0)
							Item {
								anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 10 - sidebar.inset / 4; rightMargin: 10 - sidebar.inset / 4 }
								height: SetUi.sideRow + (win.sideIcon - 22)
								Rectangle {
									anchors { fill: parent; topMargin: 1; bottomMargin: 1 }
									radius: 9
									color: entry.on ? Theme.accent : SetUi.hover
									visible: entry.on || ema.containsMouse
								}
								SetTile { id: chip; x: 8; anchors.verticalCenter: parent.verticalCenter; size: win.sideIcon; icon: entry.modelData.icon; tint: entry.modelData.tint }
								Text {
									anchors { left: chip.right; leftMargin: 9; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
									text: entry.modelData.name; elide: Text.ElideRight
									color: entry.on ? Theme.accentText : SetUi.text
									font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
								}
								MouseArea { id: ema; anchors.fill: parent; hoverEnabled: true; onClicked: { search.text = ""; win.go(entry.modelData.id) } }
							}
						}
					}
				}
			}
		}

		// ---------- top bar: back and forward, then the page's name ----------
		Rectangle {
			id: nav
			x: SetUi.sideW + 10; y: 12; width: 80; height: 38; radius: 19
			color: Theme.dark ? Qt.rgba(1, 1, 1, 0.075) : Qt.rgba(1, 1, 1, 0.94)
			border { width: 1; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(0, 0, 0, 0.09) }
			Rectangle { z: -1; x: -1; y: 1; width: parent.width + 2; height: parent.height + 1; radius: height / 2; color: Qt.rgba(0, 0, 0, Theme.dark ? 0.12 : 0.05) }
			Rectangle { anchors.centerIn: parent; width: 1; height: 16; color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12) }
			Repeater {
				model: [-1, 1]
				Item {
					id: half
					required property int modelData
					required property int index
					readonly property bool can: modelData < 0 ? win.histAt > 0 : win.histAt < win.hist.length - 1
					readonly property bool down: nma.pressed && can
					x: index * 40; width: 40; height: 38
					Rectangle {
						anchors { fill: parent; margins: 1.5 } radius: height / 2
						color: Theme.dark ? "#ffffff" : "#000000"
						opacity: half.down ? 0.16 : (nma.containsMouse && half.can ? (Theme.dark ? 0.13 : 0.086) : 0)
						Behavior on opacity { NumberAnimation { duration: Theme.fast } }
					}
					Ico {
						name: half.modelData < 0 ? "back" : "fwd"; size: 18; stroke: 2.4
						anchors.verticalCenter: parent.verticalCenter
						x: 11 + (half.down ? half.modelData * 1.8 : 0)
						color: SetUi.text; opacity: half.can ? 1 : 0.36
						Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						Behavior on opacity { NumberAnimation { duration: Theme.normal } }
					}
					MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true; onClicked: win.step(half.modelData) }
				}
			}
		}
		Text {
			id: heading
			readonly property string want: win.query !== "" ? "Search Results" : Pages.title(win.page)
			anchors { left: nav.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: nav.verticalCenter }
			elide: Text.ElideRight
			color: SetUi.text
			font { family: Theme.font; pixelSize: 17; weight: Font.ExtraBold }
			Component.onCompleted: text = want
			onWantChanged: if (Theme.motion) turn.restart(); else text = want
			SequentialAnimation {
				id: turn
				NumberAnimation { target: heading; property: "opacity"; to: 0; duration: 70 }
				ScriptAction { script: heading.text = heading.want }
				NumberAnimation { target: heading; property: "opacity"; to: 1; duration: 130; easing.type: Easing.OutQuad }
			}
		}

		// ---------- the page ----------
		// Two places take turns: the new page shows at once in one while the old one fades out of the other. Going into a
		// sub-page the old one leaves 24 px to the left, coming back to the right (200 ms); another section just fades (100 ms).
		Item {
			id: stage
			anchors { left: parent.left; leftMargin: SetUi.sideW + 1; right: parent.right; top: parent.top; topMargin: SetUi.topH; bottom: parent.bottom }
			clip: true
			property bool second: false
			property int pushed: 0
			readonly property Loader now: second ? slotB : slotA
			readonly property Loader old: second ? slotA : slotB
			readonly property bool scrolled: (results.active ? (results.item ? results.item.contentY : 0) : now.item ? now.item.contentY : 0) > 2
			function fill(slot) { slot.setSource(Qt.resolvedUrl("settings/SetPage.qml"), { win: win, page: win.page, find: win.find }) }
			function swap() {
				leave.stop(); old.source = ""
				pushed = win.dir; win.dir = 0
				second = !second
				fill(now)
				now.shift = 0; now.opacity = 1; now.z = 0
				old.z = 1
				if (Theme.motion && old.item) leave.restart(); else old.source = ""
			}
			// onPageChanged can swap before this runs; filling the other slot then would leave a greyed copy on top.
			Component.onCompleted: if (!now.item) fill(now)
			visible: win.query === ""
			Loader { id: slotA; property real shift: 0; x: shift; width: parent.width; height: parent.height; enabled: stage.now === slotA }
			Loader { id: slotB; property real shift: 0; x: shift; width: parent.width; height: parent.height; enabled: stage.now === slotB }
			ParallelAnimation {
				id: leave
				NumberAnimation { target: stage.old; property: "opacity"; from: 1; to: 0; duration: stage.pushed ? 90 : 100; easing.type: Easing.OutCubic }
				NumberAnimation { target: stage.old; property: "shift"; from: 0; to: -24 * stage.pushed; duration: stage.pushed ? 200 : 1; easing.type: Easing.OutCubic }
				NumberAnimation { target: stage.now; property: "opacity"; from: stage.pushed ? 0 : 0.4; to: 1; duration: stage.pushed ? 200 : 100; easing.type: Easing.OutQuad }
				NumberAnimation { target: stage.now; property: "shift"; from: 24 * stage.pushed; to: 0; duration: stage.pushed ? 200 : 1; easing.type: Easing.OutCubic }
				onFinished: { stage.old.source = ""; stage.now.opacity = 1; stage.now.shift = 0 }
			}
		}
		Loader {
			id: results
			anchors.fill: stage
			property var owner: win
			active: win.query !== ""
			sourceComponent: SetResults { win: results.owner; query: win.query }
		}
		// The file and folder chooser the pages share (QtQuick.Dialogs does not open in this window).
		UiFilePanel { id: filePanel }
		property alias files: filePanel
		Shortcut { sequences: ["Ctrl+F", "Meta+F"]; onActivated: search.forceActiveFocus() }
		Shortcut { sequences: ["Ctrl+[", "Alt+Left"]; onActivated: win.step(-1) }
		Shortcut { sequences: ["Ctrl+]", "Alt+Right"]; onActivated: win.step(1) }
	}
}
