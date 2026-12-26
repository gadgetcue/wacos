import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import "lib/SettingsPages.js" as Pages

// System Settings: a sidebar of sections on the left, the chosen section on the right.
LazyLoader {
	active: Shell.settingsOpen

	AppWindow {
		id: win
		title: Pages.title(page) || "System Settings"   // Apple: the title names the pane on show
		implicitWidth: 920
		implicitHeight: 640
		minimumSize: Qt.size(760, 480)
		quitOnClose: false
		onShut: Shell.settingsOpen = false

		property string page: Shell.settingsPage || Prefs.opt("settings-last", "general")   // opens where it was left
		property string query: ""
		readonly property int sideIcon: Prefs.opt("side-icon", 22)

		readonly property var sections: Pages.sidebar
		// The sidebar entry a page belongs to (a page inside General lights up General).
		function rootOf(id) { let p = id; for (let i = 0; i < 6 && Pages.parentOf(p); i++) p = Pages.parentOf(p); return p }
		readonly property string rootPage: rootOf(page)
		// Back and forward, as in a browser.
		property var hist: [page]
		property int histAt: 0
		function go(id) {
			if (id === page) return
			hist = hist.slice(0, histAt + 1).concat([id]); histAt = hist.length - 1
			page = id
		}
		function step(by) {
			const at = histAt + by
			if (at < 0 || at >= hist.length) return
			histAt = at; page = hist[at]
		}
		onPageChanged: { Shell.settingsPage = page; Prefs.setOpt("settings-last", page); if (hist[histAt] !== page) { hist = hist.slice(0, histAt + 1).concat([page]); histAt = hist.length - 1 } dropdown = null }
		// Actions a row's button can ask for by name.
		function act(name) {
			if (name === "lock") Shell.locked = true
			else if (name === "launchpad") Shell.toggle("launchpad")
			else if (name === "resetSettings") { Prefs.opts = ({}); Shell.run(["wacos-setting", "restore"]) }
			else if (name === "clearRecents") Shell.run(["sh", "-c", "rm -f \"$HOME/.local/share/recently-used.xbel\"; wacos-fileop view Recents links"])
		}
		// The pop-up list of a "pick" row: { x, y, width, options, value, choose }.
		property var dropdown: null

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

		// ---------- building blocks ----------
		component Group: Rectangle {
			default property alias rows: inner.data
			property string title: ""
			Layout.fillWidth: true
			Layout.topMargin: title ? 30 : 0
			implicitHeight: inner.implicitHeight
			radius: 12
			color: win.card
			border.width: Theme.dark ? 0 : 1
			border.color: win.sep
			Text {
				visible: parent.title.length > 0
				anchors { bottom: parent.top; bottomMargin: 6; left: parent.left; leftMargin: 12 }
				text: parent.title; color: Theme.text2
				font { family: Theme.font; pixelSize: 12; weight: Font.DemiBold }
			}
			ColumnLayout { id: inner; anchors { left: parent.left; right: parent.right } spacing: 0 }
		}
		component Row_: Item {
			id: row
			property string label: ""
			property string detail: ""
			property string value: ""
			property bool first: false
			default property alias control: slot.data
			Layout.fillWidth: true
			implicitHeight: Math.max(44, labels.implicitHeight + 16)
			Rectangle { visible: !row.first; anchors { top: parent.top; left: parent.left; right: parent.right; leftMargin: 14 } height: 1; color: win.sep }
			Column {
				id: labels
				anchors { left: parent.left; leftMargin: 14; right: slot.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
				Text { width: parent.width; text: row.label; color: Theme.text; elide: Text.ElideRight; font { family: Theme.font; pixelSize: 13 } }
				Text { width: parent.width; visible: row.detail.length > 0; text: row.detail; color: Theme.text2; wrapMode: Text.Wrap; font { family: Theme.font; pixelSize: 11 } }
			}
			Row {
				id: slot
				anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
				spacing: 8
				Text { visible: row.value.length > 0; anchors.verticalCenter: parent.verticalCenter; text: row.value; color: Theme.text2; font { family: Theme.font; pixelSize: 13 } }
			}
		}
		component Switch_: Rectangle {
			id: sw
			property bool on: false
			signal toggled(bool value)
			width: 40; height: 24; radius: 12
			color: on ? Theme.accent : (Theme.dark ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(0, 0, 0, 0.16))
			Behavior on color { ColorAnimation { duration: Theme.fast } }
			Rectangle {
				width: 20; height: 20; radius: 10; y: 2
				x: sw.on ? 18 : 2
				color: "#ffffff"
				Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
			}
			MouseArea { anchors { fill: parent; margins: -4 } onClicked: sw.toggled(!sw.on) }
		}
		component Slider_: Item {
			id: sl
			property real value: 0
			signal moved(real v)
			signal released()
			width: 220; height: 24
			Rectangle {
				anchors.verticalCenter: parent.verticalCenter
				width: parent.width; height: 6; radius: 3
				color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
				Rectangle { width: knob.x + 10; height: 6; radius: 3; color: Theme.accent }
			}
			Rectangle {
				id: knob
				width: 20; height: 20; radius: 10; y: 2
				x: Math.max(0, Math.min(1, sl.value)) * (sl.width - 20)
				color: "#ffffff"; border.width: 1; border.color: Qt.rgba(0, 0, 0, 0.18)
			}
			MouseArea {
				anchors.fill: parent
				function set(e) { sl.moved(Math.max(0, Math.min(1, (e.x - 10) / (width - 20)))) }
				onPressed: e => set(e)
				onPositionChanged: e => set(e)
				onReleased: sl.released()
			}
		}
		component Button_: Rectangle {
			id: b
			property string text: ""
			property bool primary: false
			signal clicked()
			width: bt.implicitWidth + 26; height: 26; radius: 13
			color: primary ? Theme.accent : (bma.containsMouse ? Theme.fillStrong : Theme.fill)
			scale: bma.pressed ? 0.97 : 1
			Text { id: bt; anchors.centerIn: parent; text: b.text; color: b.primary ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
			MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
		}
		component Picker: Row {
			id: pk
			property var options: []
			property var value
			signal picked(var v)
			spacing: 0
			Repeater {
				model: pk.options
				Rectangle {
					id: seg
					required property var modelData
					required property int index
					readonly property bool on: pk.value === modelData.value
					width: st.implicitWidth + 24; height: 26
					radius: 13
					color: on ? Theme.accent : "transparent"
					Text { id: st; anchors.centerIn: parent; text: seg.modelData.label; color: seg.on ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
					MouseArea { anchors.fill: parent; onClicked: pk.picked(seg.modelData.value) }
				}
			}
		}
		component Note: Text {
			Layout.fillWidth: true
			Layout.topMargin: 8
			Layout.leftMargin: 12
			Layout.rightMargin: 12
			wrapMode: Text.Wrap
			color: Theme.text2
			font { family: Theme.font; pixelSize: 12 }
		}

		// ---------- sidebar ----------
		Item {
			id: sidebar
			anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
			width: 244
			SidePanel {}

			Rectangle {
				id: search
				x: 20; y: 48; width: parent.width - 32; height: 30; radius: 15
				color: Theme.fill
				Ico { id: sIco; name: "search"; size: 14; color: Theme.text2; x: 10; anchors.verticalCenter: parent.verticalCenter }
				TextInput {
					anchors { left: sIco.right; leftMargin: 7; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
					color: Theme.text; font { family: Theme.font; pixelSize: 13 }
					clip: true
					onTextChanged: win.query = text
					Text { visible: !parent.text; text: "Search"; color: Theme.text2; font: parent.font }
				}
			}
			Flickable {
				anchors { top: search.bottom; topMargin: 10; left: parent.left; leftMargin: 8; right: parent.right; bottom: parent.bottom; bottomMargin: 10 }
				contentHeight: list.implicitHeight + 12
				clip: true
				boundsBehavior: Flickable.StopAtBounds
				Column {
					id: list
					x: 10; width: parent.width - 20
					// Signed-in person
					Rectangle {
						width: parent.width; height: 56; radius: 10
						color: "transparent"
						visible: win.query === ""
						Rectangle { id: av; x: 6; anchors.verticalCenter: parent.verticalCenter; width: 40; height: 40; radius: 20; color: Theme.accent; Ico { anchors.centerIn: parent; name: "user"; color: "#ffffff"; size: 22 } }
						Column {
							anchors { left: av.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
							Text { text: Shell.userName; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold } }
							Text { text: "Local account"; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
						}
					}
					Repeater {
						model: win.sections.filter(s => s.name.toLowerCase().includes(win.query.toLowerCase()))
						Item {
							id: entry
							required property var modelData
							required property int index
							width: list.width
							height: win.sideIcon + 10 + (gap ? 10 : 0)
							readonly property bool gap: win.query === "" && index > 0 && win.sections[index - 1].group !== modelData.group
							Rectangle {
								anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
								height: win.sideIcon + 10; radius: 8
								color: win.rootPage === entry.modelData.id ? Theme.accent : (ema.containsMouse ? Theme.fill : "transparent")
								Rectangle {
									id: chip
									x: 6; anchors.verticalCenter: parent.verticalCenter
									width: win.sideIcon; height: win.sideIcon; radius: 6
									color: entry.modelData.tint
									Ico { anchors.centerIn: parent; name: entry.modelData.icon; color: "#ffffff"; size: win.sideIcon - 8; stroke: 1.9 }
								}
								Text {
									anchors { left: chip.right; leftMargin: 9; verticalCenter: parent.verticalCenter }
									text: entry.modelData.name
									color: win.rootPage === entry.modelData.id ? Theme.accentText : Theme.text
									font { family: Theme.font; pixelSize: 13 }
								}
								MouseArea { id: ema; anchors.fill: parent; hoverEnabled: true; onClicked: win.go(entry.modelData.id) }
							}
						}
					}
				}
			}
		}

		// ---------- content ----------
		Item {
			id: contentArea
			anchors { left: sidebar.right; right: parent.right; top: parent.top; bottom: parent.bottom }
			// Back and forward capsule, then the page's name.
			Rectangle {
				id: nav
				x: 24; y: 14; width: 60; height: 30; radius: 15
				color: Theme.fill
				Repeater {
					model: [-1, 1]
					Item {
						id: half
						required property int modelData
						required property int index
						readonly property bool can: modelData < 0 ? win.histAt > 0 : win.histAt < win.hist.length - 1
						x: index * 30; width: 30; height: 30
						Rectangle { anchors { fill: parent; margins: 3 } radius: 12; color: Theme.fillStrong; visible: nma.containsMouse && half.can; scale: nma.pressed ? 0.9 : 1 }
						Ico {
							anchors.centerIn: parent; name: half.modelData < 0 ? "back" : "fwd"; size: 15; stroke: 2
							color: Theme.text; opacity: half.can ? 0.9 : 0.3
							Behavior on opacity { NumberAnimation { duration: Theme.fast } }
							x: nma.pressed && half.can ? half.modelData * 2 : 0
						}
						MouseArea { id: nma; anchors.fill: parent; hoverEnabled: true; onClicked: win.step(half.modelData) }
					}
				}
			}
			Text {
				id: heading
				anchors { left: nav.right; leftMargin: 12; verticalCenter: nav.verticalCenter }
				text: Pages.title(win.page)
				color: Theme.text
				font { family: Theme.font; pixelSize: 17; weight: Font.Bold }
			}
			Flickable {
				id: scroller
				anchors { top: nav.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
				contentHeight: pageCol.implicitHeight + 30
				clip: true
				boundsBehavior: Flickable.StopAtBounds
				onContentYChanged: win.dropdown = null
				ColumnLayout {
					id: pageCol
					x: 28; width: parent.width - 56
					spacing: 0
					// The hand-made part of a page (lists of networks, devices, pictures), then its rows from the data file.
					Loader {
						id: pages
						Layout.fillWidth: true
						visible: status === Loader.Ready
						sourceComponent: ({
							wifi: wifiPage, bluetooth: btPage, network: netPage, battery: battPage,
							appearance: lookPage, dock: dockPage, displays: displayPage, wallpaper: wallPage,
							notifications: notifPage, sound: soundPage, focus: focusPage, mac: macPage,
							windows: winPage, android: androidPage, about: aboutPage, users: usersPage,
							storage: storagePage, update: updatePage, printers: printersPage
						})[win.page] || null
					}
					Loader {
						id: generic
						Layout.fillWidth: true
						Layout.topMargin: pages.visible && Pages.page(win.page).groups.length > 0 && !Pages.page(win.page).groups[0].title ? 14 : 0
						// A new page gets a new set of rows and reads its system values again.
						property string forPage: win.page
						sourceComponent: genericPage
						onForPageChanged: { active = false; active = true; scroller.contentY = 0 }
					}
				}
			}
			// Pop-up list of a "pick" row.
			MouseArea { anchors.fill: parent; visible: win.dropdown !== null; onClicked: win.dropdown = null; z: 50 }
			Rectangle {
				id: drop
				z: 51
				visible: win.dropdown !== null
				readonly property var d: win.dropdown || { x: 0, y: 0, width: 200, options: [], value: null }
				width: Math.max(d.width, 180)
				height: Math.min(dropList.contentHeight + 10, 300)
				x: Math.max(8, Math.min(parent.width - width - 8, d.x + d.width - width))
				y: Math.max(8, Math.min(parent.height - height - 8, d.y))
				radius: 12
				color: Theme.dark ? Qt.rgba(0.17, 0.175, 0.2, 0.98) : Qt.rgba(0.98, 0.98, 0.99, 0.98)
				border { width: 1; color: Theme.line }
				opacity: visible ? 1 : 0
				scale: visible || !Theme.menuAnim ? 1 : 0.96
				transformOrigin: Item.Top
				Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				ListView {
					id: dropList
					anchors { fill: parent; margins: 5 }
					clip: true
					boundsBehavior: Flickable.StopAtBounds
					model: drop.d.options
					delegate: Rectangle {
						id: opt
						required property var modelData
						width: dropList.width; height: 28; radius: 7
						color: oma.containsMouse ? Theme.accent : "transparent"
						Ico { x: 7; anchors.verticalCenter: parent.verticalCenter; name: "check"; size: 13; stroke: 2.2; visible: String(opt.modelData[0]) === String(drop.d.value); color: oma.containsMouse ? Theme.accentText : Theme.text }
						Text { x: 27; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; text: opt.modelData[1]; elide: Text.ElideRight; color: oma.containsMouse ? Theme.accentText : Theme.text; font { family: Theme.font; pixelSize: 13 } }
						MouseArea { id: oma; anchors.fill: parent; hoverEnabled: true; onClicked: { const v = opt.modelData[0]; const f = win.dropdown.choose; win.dropdown = null; f(v) } }
					}
				}
			}
		}

		// ---------- rows from the data file ----------
		Component {
			id: genericPage
			ColumnLayout {
				id: gp
				spacing: 0
				readonly property var def: Pages.page(win.page)
				property var sys: ({})
				property var dyn: ({})
				readonly property var sysKeys: { const k = []; for (const g of def.groups) for (const r of g.rows) if (r.sys && k.indexOf(r.k) < 0) k.push(r.k); return k }
				readonly property var dynKeys: { const k = []; for (const g of def.groups) for (const r of g.rows) if (r.dyn) k.push(r.k); return k }
				function val(r) {
					if (r.sys) { const v = sys[r.k]; return v === undefined || v === null ? r.d : v }
					return Prefs.opt(r.k, r.d)
				}
				function put(r, v, quiet) {
					if (r.sys) { const s = Object.assign({}, sys); s[r.k] = v; sys = s } else Prefs.setOpt(r.k, v)
					if (!quiet) Quickshell.execDetached(["wacos-setting", "set", r.k, String(v)])
				}
				Process {
					running: gp.sysKeys.length > 0
					command: ["wacos-setting", "get"].concat(gp.sysKeys)
					stdout: StdioCollector { onStreamFinished: { try { gp.sys = JSON.parse(text) } catch (e) {} } }
				}
				Process {
					running: gp.dynKeys.length > 0
					command: ["sh", "-c", "for k in \"$@\"; do printf '%s\\t' \"$k\"; wacos-setting options \"$k\"; done", "sh"].concat(gp.dynKeys)
					stdout: StdioCollector {
						onStreamFinished: {
							const d = {}
							for (const line of text.split("\n")) { const i = line.indexOf("\t"); if (i > 0) { try { d[line.slice(0, i)] = JSON.parse(line.slice(i + 1)) } catch (e) {} } }
							gp.dyn = d
						}
					}
				}
				Repeater {
					model: gp.def.groups
					Group {
						id: grp
						required property var modelData
						required property int index
						title: modelData.title || ""
						Layout.topMargin: title ? 30 : (index > 0 ? 14 : 0)
						Repeater {
							model: grp.modelData.rows
							Row_ {
								id: orow
								required property var modelData
								required property int index
								readonly property var r: modelData
								readonly property var v: gp.val(r)
								readonly property var options: r.dyn ? (gp.dyn[r.k] || []) : (r.opts || [])
								readonly property bool segmented: r.t === "pick" && !r.dyn && options.length <= 3 && options.map(o => o[1]).join("").length < 26
								first: index === 0
								label: r.label
								detail: r.detail || ""
								value: r.t === "info" ? String(r.k ? (orow.v === undefined ? "" : orow.v) : (r.value || "")) : ""
								Switch_ { visible: orow.r.t === "toggle"; on: orow.v === true || orow.v === "true"; onToggled: nv => gp.put(orow.r, nv) }
								Picker {
									visible: orow.segmented
									options: orow.segmented ? orow.options.map(o => ({ value: o[0], label: o[1] })) : []
									value: orow.v
									onPicked: nv => gp.put(orow.r, nv)
								}
								Rectangle {
									id: pop
									visible: orow.r.t === "pick" && !orow.segmented
									width: Math.min(260, popText.implicitWidth + 44); height: 26; radius: 13
									color: pma.containsMouse ? Theme.fillStrong : Theme.fill
									readonly property string shown: { for (const o of orow.options) if (String(o[0]) === String(orow.v)) return o[1]; return orow.v === undefined || orow.v === null ? "" : String(orow.v) }
									Text { id: popText; x: 12; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; text: pop.shown; elide: Text.ElideRight; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
									Ico { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } name: "caret"; size: 13; stroke: 2.2; color: Theme.text2 }
									MouseArea {
										id: pma; anchors.fill: parent; hoverEnabled: true
										onClicked: {
											const at = pop.mapToItem(contentArea, 0, pop.height + 4)
											win.dropdown = { x: at.x, y: at.y, width: pop.width, options: orow.options, value: orow.v, choose: nv => gp.put(orow.r, nv) }
										}
									}
								}
								Slider_ {
									visible: orow.r.t === "slider"
									width: 200
									readonly property real lo: orow.r.min || 0
									readonly property real hi: orow.r.max === undefined ? 1 : orow.r.max
									value: (Number(orow.v) - lo) / (hi - lo)
									onMoved: f => { let nv = lo + f * (hi - lo); if (orow.r.step) nv = Math.round(nv / orow.r.step) * orow.r.step; gp.put(orow.r, nv, true) }
									onReleased: Quickshell.execDetached(["wacos-setting", "set", orow.r.k, String(gp.val(orow.r))])
								}
								Text {
									visible: orow.r.t === "slider" && !!orow.r.step
									anchors.verticalCenter: parent.verticalCenter
									text: String(Math.round(Number(orow.v))); color: Theme.text2; font { family: Theme.font; pixelSize: 12 }
								}
								Rectangle {
									visible: orow.r.t === "text"
									width: 200; height: 26; radius: 8
									color: Theme.fill
									border { width: field.activeFocus ? 2 : 0; color: Theme.accent }
									TextInput {
										id: field
										anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
										verticalAlignment: TextInput.AlignVCenter
										clip: true; selectByMouse: true
										color: Theme.text; selectionColor: Theme.highlight
										font { family: Theme.font; pixelSize: 13 }
										text: orow.v === undefined || orow.v === null ? "" : String(orow.v)
										onEditingFinished: if (text !== String(orow.v)) gp.put(orow.r, text)
									}
								}
								Button_ {
									visible: orow.r.t === "button"
									text: orow.r.text || "Open"
									onClicked: { if (orow.r.act) win.act(orow.r.act); else Shell.run(orow.r.run) }
								}
								Ico { visible: orow.r.t === "link"; anchors.verticalCenter: parent.verticalCenter; name: "chevron"; size: 14; stroke: 2; color: Theme.text2 }
								MouseArea { parent: orow; anchors.fill: parent; visible: orow.r.t === "link"; z: -1; onClicked: win.go(orow.r.page) }
							}
						}
					}
				}
			}
		}

		// ---------- pages ----------
		Component {
			id: wifiPage
			ColumnLayout {
				id: wp
				spacing: 0
				readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
				readonly property var nets: device ? [...device.networks.values].sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
				property var asking: null
				Binding { target: wp.device; property: "scannerEnabled"; value: true; when: wp.device !== null }
				Group {
					Row_ {
						first: true; label: "Wi-Fi"
						detail: !Networking.wifiHardwareEnabled ? "Turned off by a hardware switch" : (wp.device ? "" : "No Wi-Fi adapter was found on this computer")
						Switch_ { on: Networking.wifiEnabled && wp.device !== null; opacity: wp.device ? 1 : 0.45; onToggled: v => Networking.wifiEnabled = v }
					}
				}
				Group {
					title: "Networks"
					visible: Networking.wifiEnabled && wp.device !== null
					Repeater {
						model: wp.nets
						Row_ {
							id: nr
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.name
							detail: modelData.connected ? "Connected" : (modelData.stateChanging ? "Connecting…" : (modelData.security === WifiSecurityType.Open ? "Open network" : (modelData.known ? "Saved" : "")))
							Ico { anchors.verticalCenter: parent.verticalCenter; visible: nr.modelData.security !== WifiSecurityType.Open; name: "lock"; size: 14; color: Theme.text2 }
							Ico { anchors.verticalCenter: parent.verticalCenter; name: "wifi"; size: 16; color: Theme.text; opacity: 0.35 + 0.65 * nr.modelData.signalStrength }
							Button_ {
								text: nr.modelData.connected ? "Disconnect" : "Connect"
								onClicked: {
									if (nr.modelData.connected) nr.modelData.disconnect()
									else if (nr.modelData.known || nr.modelData.security === WifiSecurityType.Open) nr.modelData.connect()
									else wp.asking = nr.modelData
								}
							}
							Button_ { visible: nr.modelData.known; text: "Forget"; onClicked: nr.modelData.forget() }
						}
					}
					Row_ { visible: wp.nets.length === 0; first: true; label: "Looking for networks…" }
				}
				Group {
					title: wp.asking ? "Password for “" + wp.asking.name + "”" : ""
					visible: wp.asking !== null
					Row_ {
						first: true; label: ""
						Rectangle {
							width: 240; height: 28; radius: 14; color: Theme.fill
							TextInput {
								id: psk
								anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
								verticalAlignment: TextInput.AlignVCenter
								echoMode: TextInput.Password
								color: Theme.text; font { family: Theme.font; pixelSize: 13 }
								clip: true
								// Ready for typing as soon as the password row appears.
								onVisibleChanged: if (visible) forceActiveFocus()
								onAccepted: join.clicked()
							}
						}
						Button_ { text: "Cancel"; onClicked: { psk.text = ""; wp.asking = null } }
						Button_ { id: join; primary: true; text: "Join"; onClicked: { if (psk.text.length >= 8) { wp.asking.connectWithPsk(psk.text); psk.text = ""; wp.asking = null } } }
					}
				}
			}
		}
		Component {
			id: btPage
			ColumnLayout {
				id: bp
				spacing: 0
				readonly property var adapter: Bluetooth.defaultAdapter
				Binding { target: bp.adapter; property: "discovering"; value: true; when: bp.adapter !== null && bp.adapter.enabled }
				Group {
					Row_ {
						first: true; label: "Bluetooth"
						detail: bp.adapter ? (bp.adapter.enabled ? "This computer is discoverable as “" + bp.adapter.name + "” while this page is open" : "") : "No Bluetooth adapter was found on this computer"
						Switch_ { on: bp.adapter ? bp.adapter.enabled : false; onToggled: v => { if (bp.adapter) bp.adapter.enabled = v } }
					}
				}
				Group {
					title: "Devices"
					visible: bp.adapter !== null && bp.adapter.enabled
					Repeater {
						model: bp.adapter ? [...bp.adapter.devices.values].sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired)) : []
						Row_ {
							id: dr
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.name || modelData.address
							detail: modelData.connected ? ("Connected" + (modelData.batteryAvailable ? ", battery " + Math.round(modelData.battery * 100) + "%" : "")) : (modelData.pairing ? "Pairing…" : (modelData.paired ? "Not connected" : ""))
							Button_ {
								text: dr.modelData.connected ? "Disconnect" : (dr.modelData.paired ? "Connect" : "Pair")
								onClicked: {
									if (dr.modelData.connected) dr.modelData.disconnect()
									else if (dr.modelData.paired) dr.modelData.connect()
									else { dr.modelData.trusted = true; dr.modelData.pair() }
								}
							}
							Button_ { visible: dr.modelData.paired; text: "Forget"; onClicked: dr.modelData.forget() }
						}
					}
					Row_ { visible: !bp.adapter || bp.adapter.devices.values.length === 0; first: true; label: "Looking for devices…" }
				}
			}
		}
		Component {
			id: netPage
			ColumnLayout {
				spacing: 0
				Group {
					Repeater {
						model: Networking.devices.values
						Row_ {
							required property var modelData
							required property int index
							first: index === 0
							label: (modelData.type === DeviceType.Wifi ? "Wi-Fi" : "Ethernet") + " (" + modelData.name + ")"
							detail: modelData.address || ""
							value: modelData.connected ? "Connected" : "Not connected"
						}
					}
					Row_ { visible: Networking.devices.values.length === 0; first: true; label: "No network adapters were found" }
				}
				Group {
					title: "Details"
					Row_ { first: true; label: "IP address"; value: win.facts.ip || "None" }
					Row_ { label: "Computer name"; value: win.facts.host || "" }
				}
			}
		}
		Component {
			id: battPage
			ColumnLayout {
				spacing: 0
				readonly property var dev: UPower.displayDevice
				Group {
					Row_ {
						first: true; label: "Battery level"
						value: parent.parent.parent.dev && parent.parent.parent.dev.isLaptopBattery ? Math.round(parent.parent.parent.dev.percentage * 100) + "%" : "No battery"
					}
					Row_ { label: "Power source"; value: UPower.onBattery ? "Battery" : "Power adapter" }
				}
				Group {
					title: "Energy Mode"
					Row_ {
						first: true; label: "Mode"
						detail: "Low Power makes the battery last longer. High Power gives the best speed."
						Picker {
							options: PowerProfiles.hasPerformanceProfile
								? [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }, { label: "High Power", value: PowerProfile.Performance }]
								: [{ label: "Low Power", value: PowerProfile.PowerSaver }, { label: "Automatic", value: PowerProfile.Balanced }]
							value: PowerProfiles.profile
							onPicked: v => PowerProfiles.profile = v
						}
					}
				}
			}
		}
		Component {
			id: generalPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "About"; Button_ { text: "Open"; onClicked: win.page = "about" } }
					Row_ { label: "Software"; value: win.facts.os || "" }
					Row_ { label: "Storage"; value: win.facts.disk || "" }
				}
				Group {
					title: "Session"
					Row_ { first: true; label: "Lock the screen"; Button_ { text: "Lock Now"; onClicked: Shell.locked = true } }
					Row_ { label: "Restart the computer"; Button_ { text: "Restart…"; onClicked: Shell.run(["systemctl", "reboot"]) } }
					Row_ { label: "Shut down the computer"; Button_ { text: "Shut Down…"; onClicked: Shell.run(["systemctl", "poweroff"]) } }
				}
			}
		}
		Component {
			id: lookPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ {
						first: true; label: "Appearance"
						Picker { options: [{ label: "Light", value: false }, { label: "Dark", value: true }]; value: Prefs.dark; onPicked: v => Prefs.dark = v }
					}
					Row_ {
						label: "Accent colour"
						Row {
							spacing: 8
							Repeater {
								model: ["#3b8dff", "#a55eea", "#ff5fa2", "#ff5f57", "#ff9f0a", "#f7c600", "#34c759", "#8e8e93"]
								Rectangle {
									id: dot
									required property string modelData
									width: 20; height: 20; radius: 10; color: modelData
									border.width: Qt.colorEqual(Prefs.accent, modelData) ? 2 : 0
									border.color: Theme.text
									MouseArea { anchors.fill: parent; onClicked: Prefs.accent = dot.modelData }
								}
							}
						}
					}
				}
				Group {
					title: "Liquid Glass"
					Row_ {
						first: true; label: "Liquid Glass style"
						detail: "Bends what is behind the Dock, menu bar, panels and widgets at their edges. Off gives flat frosted glass."
						Switch_ { on: Prefs.glassLiquid; onToggled: v => Prefs.glassLiquid = v }
					}
					Row_ {
						label: "Clear"
						detail: "Drag toward Tinted for more blur and a stronger tint."
						Slider_ { value: Prefs.glassLevel / 100; onMoved: v => Prefs.glassLevel = Math.round(v * 100) }
					}
					Row_ {
						visible: Prefs.glassLiquid
						label: "Edge bending"
						Slider_ { value: Prefs.glassBend / 100; onMoved: v => Prefs.glassBend = Math.round(v * 100) }
					}
					Row_ {
						label: "Glass in app windows"
						Picker { options: [{ label: "Liquid", value: "liquid" }, { label: "Frosted", value: "frosted" }, { label: "Off", value: "off" }]; value: Prefs.appGlass; onPicked: v => Prefs.appGlass = v }
					}
					Row_ { label: "Glass rim"; Switch_ { on: Prefs.glassRim; onToggled: v => Prefs.glassRim = v } }
					Row_ { visible: Prefs.glassLiquid; label: "Remove grain"; Switch_ { on: !Prefs.glassGrain; onToggled: v => Prefs.glassGrain = !v } }
				}
			}
		}
		Component {
			id: dockPage
			ColumnLayout {
				spacing: 0
				Group {
					title: ""
					Row_ { first: true; label: "Dock size"; Slider_ { value: (Prefs.dockIcon - 32) / 64; onMoved: v => Prefs.dockIcon = Math.round(32 + v * 64) } }
					Row_ { label: "Magnification"; Switch_ { on: Prefs.magnify; onToggled: v => Prefs.magnify = v } }
				}
				Group {
					title: "Desktop"
					Row_ { first: true; label: "Show widgets on the desktop"; Switch_ { on: Prefs.showWidgets; onToggled: v => Prefs.showWidgets = v } }
					Row_ { label: "Show what is playing at the top of the screen"; Switch_ { on: Prefs.showIsland; onToggled: v => Prefs.showIsland = v } }
				}
			}
		}
		Component {
			id: displayPage
			ColumnLayout {
				spacing: 0
				Group {
					Repeater {
						model: Quickshell.screens
						Row_ {
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.model || modelData.name
							value: modelData.width + " × " + modelData.height
						}
					}
				}
				Group {
					title: "Brightness"
					Row_ {
						first: true; label: "Brightness"
						Slider_ { value: win.brightness; onMoved: v => { win.brightness = v; Shell.run(["brightnessctl", "-q", "set", Math.max(2, Math.round(v * 100)) + "%"]) } }
					}
				}
			}
		}
		Component {
			id: wallPage
			ColumnLayout {
				id: wpg
				spacing: 0
				property var pictures: []
				Process {
					running: true
					command: ["sh", "-c", "ls -1 /usr/share/wacos/wallpapers/*.jpg /usr/share/wacos/wallpapers/*.png \"$HOME\"/Pictures/*.jpg \"$HOME\"/Pictures/*.png 2>/dev/null"]
					stdout: StdioCollector { onStreamFinished: wpg.pictures = text.split("\n").filter(l => l.length > 0) }
				}
				Note { Layout.topMargin: 0; text: "Pictures from your Pictures folder appear here too." }
				Flow {
					Layout.fillWidth: true
					Layout.topMargin: 12
					spacing: 12
					Repeater {
						model: [""].concat(wpg.pictures)
						Rectangle {
							id: thumb
							required property string modelData
							width: 188; height: 118; radius: 12
							color: win.card
							border.width: Prefs.wallpaper === modelData ? 3 : 0
							border.color: Theme.accent
							clip: true
							Image {
								anchors { fill: parent; margins: 3 }
								source: thumb.modelData === "" ? Qt.resolvedUrl("assets/wallpaper.jpg") : "file://" + thumb.modelData
								fillMode: Image.PreserveAspectCrop
								sourceSize.width: 376
								asynchronous: true
							}
							MouseArea { anchors.fill: parent; onClicked: Prefs.wallpaper = thumb.modelData }
						}
					}
				}
			}
		}
		Component {
			id: notifPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ {
						first: true; label: "Waiting notifications"; value: String(Shell.notifications.length)
						Button_ { text: "Clear All"; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
					}
				}
			}
		}
		Component {
			id: focusPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ {
						first: true; label: "Do Not Disturb"
						detail: "Notifications are kept but no banners are shown."
						Switch_ { on: Shell.doNotDisturb; onToggled: v => Shell.doNotDisturb = v }
					}
				}
			}
		}
		Component {
			id: usersPage
			ColumnLayout {
				id: up
				spacing: 0
				property var people: []
				property string newName: ""
				Process {
					id: peopleProc
					running: true
					command: ["sh", "-c", "getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1\"\\t\"$5\"\\t\"$6}'; echo; id -Gn"]
					stdout: StdioCollector {
						onStreamFinished: {
							const parts = text.split("\n\n")
							up.people = parts[0].split("\n").filter(l => l).map(l => { const f = l.split("\t"); return { login: f[0], name: (f[1] || "").split(",")[0] || f[0], home: f[2] } })
						}
					}
				}
				Group {
					Repeater {
						model: up.people
						Row_ {
							id: ur
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.name
							detail: modelData.login === Shell.userName ? "This account (" + modelData.login + ")" : modelData.login
							Rectangle {
								visible: ur.modelData.login === Shell.userName
								width: 180; height: 26; radius: 8; color: Theme.fill
								border { width: nameField.activeFocus ? 2 : 0; color: Theme.accent }
								TextInput {
									id: nameField
									anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
									verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
									color: Theme.text; selectionColor: Theme.highlight; font { family: Theme.font; pixelSize: 13 }
									text: ur.modelData.name
									onEditingFinished: if (text && text !== ur.modelData.name) { Shell.run(["pkexec", "usermod", "-c", text, ur.modelData.login]); refresh.restart() }
								}
							}
							Button_ { visible: ur.modelData.login !== Shell.userName; text: "Delete…"; onClicked: { Shell.run(["konsole", "-e", "sh", "-c", "echo 'Delete the user " + ur.modelData.login + " and their files? Type yes:'; read a; [ \"$a\" = yes ] && pkexec deluser --remove-home " + ur.modelData.login]); refresh.restart() } }
						}
					}
				}
				Timer { id: refresh; interval: 4000; onTriggered: { peopleProc.running = false; peopleProc.running = true } }
				Group {
					title: "Add a User"
					Row_ {
						first: true; label: "Account name"; detail: "Small letters and digits. A Terminal then asks for the new person's password."
						Rectangle {
							width: 160; height: 26; radius: 8; color: Theme.fill
							border { width: addField.activeFocus ? 2 : 0; color: Theme.accent }
							TextInput {
								id: addField
								anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
								verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
								color: Theme.text; selectionColor: Theme.highlight; font { family: Theme.font; pixelSize: 13 }
								validator: RegularExpressionValidator { regularExpression: /[a-z][a-z0-9]{0,30}/ }
							}
						}
						Button_ { text: "Add User…"; opacity: addField.text ? 1 : 0.45; onClicked: if (addField.text) { Shell.run(["konsole", "-e", "pkexec", "adduser", addField.text]); addField.text = ""; refresh.restart() } }
					}
				}
			}
		}
		Component {
			id: storagePage
			ColumnLayout {
				id: stp
				spacing: 0
				property var parts: []
				property var disk: ({ used: 0, size: 1, free: "" })
				Process {
					running: true
					command: ["sh", "-c", "df -B1 --output=used,size,avail \"$HOME\" | tail -1; cd \"$HOME\" && for d in Documents Downloads Pictures Music Videos Desktop Applications .local/share/Trash; do [ -d \"$d\" ] && printf '%s\\t%s\\n' \"$(du -sb \"$d\" 2>/dev/null | cut -f1)\" \"$d\"; done"]
					stdout: StdioCollector {
						onStreamFinished: {
							const lines = text.split("\n").filter(l => l)
							const d = lines[0].trim().split(/\s+/).map(Number)
							stp.disk = { used: d[0], size: d[1], free: stp.human(d[2]) }
							stp.parts = lines.slice(1).map(l => { const f = l.split("\t"); return { bytes: Number(f[0]), name: f[1] === ".local/share/Trash" ? "Trash" : f[1] } }).sort((a, b) => b.bytes - a.bytes)
						}
					}
				}
				function human(b) { const u = ["bytes", "KB", "MB", "GB", "TB"]; let i = 0; while (b >= 1000 && i < 4) { b /= 1000; i++ } return (i ? b.toFixed(b < 10 ? 1 : 0) : b) + " " + u[i] }
				Group {
					Row_ { first: true; label: "This disk"; detail: stp.human(stp.disk.used) + " used of " + stp.human(stp.disk.size); value: stp.disk.free + " free" }
					Item {
						Layout.fillWidth: true; implicitHeight: 26
						Rectangle {
							x: 14; width: parent.width - 28; height: 10; radius: 5; color: Theme.fill
							Rectangle { width: parent.width * Math.min(1, stp.disk.used / stp.disk.size); height: 10; radius: 5; color: stp.disk.used / stp.disk.size > 0.9 ? "#ff453a" : Theme.accent }
						}
					}
				}
				Group {
					title: "Your Folders"
					Repeater {
						model: stp.parts
						Row_ {
							id: sr
							required property var modelData
							required property int index
							first: index === 0; label: modelData.name; value: stp.human(modelData.bytes)
							Button_ { text: "Show"; onClicked: Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/" + (sr.modelData.name === "Trash" ? ".local/share/Trash/files" : sr.modelData.name)]) }
						}
					}
				}
			}
		}
		Component {
			id: updatePage
			ColumnLayout {
				id: upd
				spacing: 0
				property int count: -1
				Process {
					id: updCheck
					running: true
					command: ["sh", "-c", "apt list --upgradable 2>/dev/null | grep -c upgradable"]
					stdout: StdioCollector { onStreamFinished: upd.count = parseInt(text) || 0 }
				}
				Group {
					Row_ { first: true; label: "Installed"; value: win.facts.os || "" }
					Row_ {
						label: upd.count < 0 ? "Checking…" : upd.count === 0 ? "WacOS is up to date" : upd.count + " updates are ready"
						detail: "Updates come from the software sources of the system and need the internet."
						Button_ { text: "Check Now"; onClicked: { upd.count = -1; Shell.run(["konsole", "-e", "sh", "-c", "pkexec apt-get update; echo; echo Done. You can close this window.; read a"]); recheck.restart() } }
						Button_ { primary: true; visible: upd.count > 0; text: "Update Now"; onClicked: Shell.run(["konsole", "-e", "sh", "-c", "pkexec apt-get -y full-upgrade; echo; echo Done. You can close this window.; read a"]) }
					}
				}
				Timer { id: recheck; interval: 20000; onTriggered: { updCheck.running = false; updCheck.running = true } }
			}
		}
		Component {
			id: printersPage
			ColumnLayout {
				id: prp
				spacing: 0
				property var list: []
				Process {
					running: true
					command: ["sh", "-c", "LANG=C lpstat -e 2>/dev/null"]
					stdout: StdioCollector { onStreamFinished: prp.list = text.split("\n").filter(l => l) }
				}
				Group {
					Repeater {
						model: prp.list
						Row_ {
							id: pr
							required property string modelData
							required property int index
							first: index === 0; label: modelData
							Button_ { text: "Print Queue"; onClicked: Shell.run(["xdg-open", "http://localhost:631/printers/" + pr.modelData]) }
						}
					}
					Row_ { visible: prp.list.length === 0; first: true; label: "No printers have been added" }
				}
			}
		}
		Component {
			id: soundPage
			ColumnLayout {
				id: sp
				spacing: 0
				readonly property var sink: Pipewire.defaultAudioSink
				readonly property var source: Pipewire.defaultAudioSource
				Group {
					title: ""
					Row_ {
						first: true; label: "Output volume"
						Slider_ { value: sp.sink && sp.sink.audio ? sp.sink.audio.volume : 0; onMoved: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.volume = v } }
					}
					Row_ { label: "Mute"; Switch_ { on: sp.sink && sp.sink.audio ? sp.sink.audio.muted : false; onToggled: v => { if (sp.sink && sp.sink.audio) sp.sink.audio.muted = v } } }
				}
				Group {
					title: "Output"
					Repeater {
						model: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
						Row_ {
							id: or_
							required property var modelData
							required property int index
							first: index === 0
							label: modelData.description || modelData.nickname || modelData.name
							Ico { visible: or_.modelData === sp.sink; name: "check"; size: 16; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
							Button_ { visible: or_.modelData !== sp.sink; text: "Use"; onClicked: Pipewire.preferredDefaultAudioSink = or_.modelData }
						}
					}
					Row_ { visible: !sp.sink; first: true; label: "No sound output was found" }
				}
				Group {
					title: "Input"
					Row_ {
						first: true; label: sp.source ? (sp.source.description || sp.source.name) : "No microphone was found"
						Slider_ { visible: sp.source !== null && sp.source.audio !== null; value: sp.source && sp.source.audio ? sp.source.audio.volume : 0; onMoved: v => { if (sp.source && sp.source.audio) sp.source.audio.volume = v } }
					}
				}
			}
		}
		Component {
			id: lockPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Lock the screen now"; detail: "You can also press Super + L."; Button_ { text: "Lock Now"; onClicked: Shell.locked = true } }
				}
			}
		}
		Component {
			id: macPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Mac app layer"; value: win.facts.darling ? "Installed (" + win.facts.darling + ")" : "Not installed" }
					Row_ { label: "Install an app"; detail: "Open a .dmg file and drag the app to Applications, as on a Mac. It then appears in Applications and Spotlight."; Button_ { text: "Open Applications Folder"; onClicked: Shell.run(["wacos-open", "--mac-applications"]) } }
					Row_ { label: "Refresh the list of installed Mac apps"; Button_ { text: "Refresh"; onClicked: Shell.run(["wacos-mac", "sync"]) } }
					Row_ { label: "Keep Mac apps ready"; detail: "Starts the Mac app layer quietly after you sign in, so the first Mac app opens faster. Uses some memory while no Mac app is open."; Switch_ { on: Prefs.opt("mac-keep-ready", true); onToggled: v => { Prefs.setOpt("mac-keep-ready", v); if (v) Shell.run(["wacos-mac", "warm"]) } } }
				}
				Note { text: "Apps made for Intel Macs run directly. Apps made only for Apple silicon are translated, which is slower. Some apps do not run yet." }
			}
		}
		Component {
			id: winPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Windows app layer"; value: win.facts.wine || "Not installed" }
					Row_ { label: "Install an app"; detail: "Open a .exe or .msi file. It is installed and added to Applications."; }
					Row_ { label: "Windows settings"; Button_ { text: "Open"; onClicked: Shell.run(["winecfg"]) } }
				}
			}
		}
		Component {
			id: androidPage
			ColumnLayout {
				spacing: 0
				Group {
					Row_ { first: true; label: "Android app layer"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
					Row_ {
						label: "Android system"; value: win.facts.waydroidInit === "yes" ? "Ready" : "Not downloaded yet"
						detail: win.facts.waydroidInit === "yes" ? "" : "The Android system is about 1 GB and is downloaded once."
						Button_ { visible: win.facts.waydroidInit !== "yes"; text: "Set Up…"; onClicked: Shell.run(["wacos-android", "setup"]) }
					}
					Row_ { label: "Install an app"; detail: "Open an .apk file. It is installed and added to Applications."; }
				}
			}
		}
		Component {
			id: aboutPage
			ColumnLayout {
				spacing: 0
				Item {
					Layout.fillWidth: true
					implicitHeight: 120
					Column {
						anchors.centerIn: parent
						spacing: 6
						Ico { anchors.horizontalCenter: parent.horizontalCenter; name: "logo"; size: 54; color: Theme.text; stroke: 1.5 }
						Text { anchors.horizontalCenter: parent.horizontalCenter; text: "WacOS"; color: Theme.text; font { family: Theme.font; pixelSize: 22; weight: Font.Bold } }
						Text { anchors.horizontalCenter: parent.horizontalCenter; text: win.facts.os || ""; color: Theme.text2; font { family: Theme.font; pixelSize: 12 } }
					}
				}
				Group {
					Row_ { first: true; label: "Name"; value: win.facts.host || "" }
					Row_ { label: "Processor"; value: (win.facts.cpu || "") + (win.facts.cores ? " (" + win.facts.cores + " cores)" : "") }
					Row_ { label: "Graphics"; value: win.facts.gpu || "" }
					Row_ { label: "Memory"; value: win.facts.mem || "" }
					Row_ { label: "Storage"; value: win.facts.disk || "" }
					Row_ { label: "Kernel"; value: win.facts.kernel || "" }
				}
				Group {
					title: "App Support"
					Row_ { first: true; label: "Mac apps"; value: win.facts.darling || "Not installed" }
					Row_ { label: "Windows apps"; value: win.facts.wine || "Not installed" }
					Row_ { label: "Android apps"; value: win.facts.waydroid ? "Waydroid " + win.facts.waydroid : "Not installed" }
				}
			}
		}
	}
}
