import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// The opened Island: the clock and battery, a Now Playing strip, live activities, the Smart Stack,
// the tab bar and the chosen tab. Drawn at a fixed width; the shape springs to its height.
Item {
	id: sheet
	readonly property real pad: 16
	readonly property real naturalWidth: 440
	readonly property real naturalHeight: Math.min(820, col.implicitHeight + pad * 2)
	readonly property bool atTop: scroll.contentY <= 0
	readonly property real inner: naturalWidth - pad * 2
	width: naturalWidth; height: naturalHeight

	Flickable {
		id: scroll
		anchors { fill: parent; margins: sheet.pad; rightMargin: 0 }   // the page dots sit in the right margin
		contentHeight: col.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds
		interactive: contentHeight > height

		Column {
			id: col
			width: sheet.inner
			spacing: 12

			// ---- the top line ----
			Item {
				width: parent.width; height: 30
				SystemClock { id: now; precision: SystemClock.Minutes }
				Row {
					anchors.verticalCenter: parent.verticalCenter; spacing: 8
					visible: Isle.view !== "edit"
					IslandText { visible: Isle.on("island-top-clock"); text: Qt.formatTime(now.date, "h:mm"); size: 20; bold: true }
					IslandText { anchors.baseline: parent.children[0].baseline; text: Qt.formatDate(now.date, "ddd d MMM"); dim: true }
				}
				IslandText { visible: Isle.view === "edit"; anchors.verticalCenter: parent.verticalCenter; text: "Edit the Island"; size: 16; bold: true }
				Row {
					anchors { right: parent.right; verticalCenter: parent.verticalCenter }
					spacing: 6
					Row {
						visible: Isle.on("island-top-battery") && Isle.battery !== null && Isle.view !== "edit"
						anchors.verticalCenter: parent.verticalCenter; spacing: 4
						IslandText { text: Math.round(Isle.batteryLevel * 100) + "%"; size: 12; dim: true; anchors.verticalCenter: parent.verticalCenter }
						Ico { name: Isle.charging ? "bolt" : "batt"; size: 16; color: Isle.batteryLevel <= 0.2 && !Isle.charging ? "#ff453a" : "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
						Item { width: 4; height: 1 }
					}
					IslandButton { visible: Isle.view === "" && Isle.on("island-search"); size: 28; quiet: true; icon: "search"; onClicked: { Isle.query = ""; Isle.view = "search" } }
					IslandButton { visible: Isle.view === "" && Isle.on("island-siri"); size: 28; quiet: true; icon: "sparkle"; onClicked: { Isle.open = false; Isle.view = "siri" } }
					IslandButton { visible: Isle.view === "" && Isle.on("island-note-pill") && Isle.on("island-notes"); size: 28; quiet: true; icon: "note"; onClicked: Isle.tab = "note" }
					IslandButton { visible: Isle.view === ""; size: 28; quiet: true; icon: "pen"; onClicked: Isle.view = "edit" }
					IslandButton { visible: Isle.view === ""; size: 28; quiet: true; icon: "settings"; onClicked: { Isle.close(); Shell.openSettings("island") } }
					IslandButton { visible: Isle.view !== ""; size: 28; label: "Done"; onClicked: Isle.view = "" }
				}
			}

			// ---- search, the calculator and the edit list take over the body ----
			Loader { width: parent.width; active: Isle.view === "search"; visible: active; sourceComponent: searchView }
			IslandCard { visible: Isle.view === "calc"; cid: visible ? "calculator" : ""; w: sheet.inner }
			Loader { width: parent.width; active: Isle.view === "edit"; visible: active; sourceComponent: editView }
			Loader { width: parent.width; active: Isle.view === "prompter"; visible: active; source: active ? "IslandPrompter.qml" : "" }

			// ---- Now Playing strip ----
			Rectangle {
				visible: Isle.view === "" && Isle.player !== null && Isle.on("island-media") && Isle.on("island-np-strip") && Isle.tab !== "nowplaying"
				width: parent.width; height: 52; radius: 18; color: Qt.rgba(1, 1, 1, 0.08)
				Rectangle { id: sart; x: 8; y: 8; width: 36; height: 36; radius: 9; color: "#2b2d36"; clip: true
					Ico { anchors.centerIn: parent; name: "music"; size: 16; color: "#8a8d99" }
					Image { anchors.fill: parent; source: Isle.player ? Isle.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(108, 108) } }
				Column {
					anchors { left: sart.right; leftMargin: 10; right: sbtn.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
					IslandText { width: parent.width; text: Isle.lyricLine !== "" && Isle.on("island-lyrics-pill") ? Isle.lyricLine : (Isle.player ? Isle.player.trackTitle || "Not Playing" : ""); bold: true }
					IslandText { width: parent.width; text: Isle.player ? (Isle.player.trackArtist || Isle.player.identity || "") : ""; dim: true; size: 12 }
				}
				MouseArea { anchors.fill: parent; onClicked: Isle.tab = "nowplaying" }
				Row {
					id: sbtn
					anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
					spacing: 4
					IslandButton { size: 30; quiet: true; icon: "prev"; onClicked: if (Isle.player && Isle.player.canGoPrevious) Isle.player.previous() }
					IslandButton { size: 30; quiet: true; icon: Isle.playing ? "pause" : "play"; filled: true; onClicked: Isle.playPause() }
					IslandButton { size: 30; quiet: true; icon: "next"; onClicked: if (Isle.player && Isle.player.canGoNext) Isle.player.next() }
				}
			}

			// ---- the tab bar first, in the Classic layout ----
			Loader { width: parent.width; active: Isle.classic && bar.wanted; visible: active; sourceComponent: tabBar }

			// ---- Smart Stack ----
			Item {
				id: stackBox
				visible: Isle.view === "" && Isle.on("island-stack") && Isle.stack.length > 0 && !Isle.classic
				width: parent.width
				height: (current.item ? current.item.height : 96) + (depth > 0 ? 6 * depth : 0)
				Behavior on height { enabled: Theme.motion; NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
				readonly property int depth: Isle.on("island-stack-depth") ? Math.min(2, Isle.stack.length - 1) : 0
				property int at: 0
				property int dir: 1
				readonly property string cid: Isle.stack.length > 0 ? Isle.stack[Math.min(at, Isle.stack.length - 1)] : ""
				property string gone: ""                      // the card sliding out
				property real turn: 0                         // 1 just after a change, 0 at rest
				readonly property real pitch: (current.item ? current.item.height : 96) + 16
				function jump(to) {
					const n = Isle.stack.length, i = Math.max(0, Math.min(n - 1, to))
					if (i === at) return
					gone = cid; dir = i > at ? 1 : -1; at = i
					slide.restart(); rotate.restart()
				}
				function go(by) { jump(Math.min(at, Isle.stack.length - 1) + by) }
				// Opening the Island starts on the card that matters now.
				Component.onCompleted: {
					if (!Isle.on("island-suggestions")) return
					const h = new Date().getHours()
					const pick = Isle.activities.length > 0 ? "activities" : Isle.playing ? "media" : h < 10 ? "calendar" : h >= 21 ? "rings" : ""
					const i = Isle.stack.indexOf(pick); if (i >= 0) at = i
				}
				Timer { id: rotate; interval: 9000; repeat: true; running: Isle.on("island-smart-rotate", false) && Isle.open && !stackHover.hovered; onTriggered: stackBox.at >= Isle.stack.length - 1 ? stackBox.jump(0) : stackBox.go(1) }
				HoverHandler { id: stackHover }

				// the cards waiting behind: two thin edges under the front one
				Repeater {
					model: stackBox.depth
					Rectangle {
						required property int index
						anchors.horizontalCenter: parent.horizontalCenter
						y: (current.item ? current.item.height : 96) - 18 + 6 * (index + 1)
						width: parent.width - 20 * (index + 1); height: 18; radius: 14
						color: Qt.rgba(1, 1, 1, 0.07 - 0.02 * index); z: -1
					}
				}
				// One card shows; the stack turns up and down, both cards moving together.
				Item {
					width: parent.width; height: current.item ? current.item.height : 96
					clip: stackBox.turn > 0 || drag.active
					Loader {
						id: current
						width: parent.width
						y: stackBox.dir * stackBox.turn * stackBox.pitch + drag.shift
						sourceComponent: IslandCard { cid: stackBox.cid; w: sheet.inner; pinnable: true }
					}
					Loader {
						width: parent.width
						y: stackBox.dir * (stackBox.turn - 1) * stackBox.pitch
						active: stackBox.turn > 0 && stackBox.gone !== ""
						sourceComponent: IslandCard { cid: stackBox.gone; w: sheet.inner }
					}
					DragHandler {
						id: drag
						property real shift: 0
						property real last: 0
						target: null; xAxis.enabled: false; yAxis.enabled: true
						onTranslationChanged: if (active) { last = translation.y; shift = translation.y * ((stackBox.at === 0 && translation.y > 0) || (stackBox.at === Isle.stack.length - 1 && translation.y < 0) ? 0.25 : 1) }
						onActiveChanged: if (!active) { const d = last; last = 0; shift = 0; if (Math.abs(d) > 30) stackBox.go(d < 0 ? 1 : -1) }
					}
				}
				NumberAnimation { id: slide; target: stackBox; property: "turn"; from: 1; to: 0; duration: Theme.motion ? 320 : 0; easing.type: Easing.OutQuint }
				WheelHandler {
					acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
					property real sum: 0
					onWheel: e => {
						sum += Math.abs(e.angleDelta.y) >= Math.abs(e.angleDelta.x) ? -e.angleDelta.y : -e.angleDelta.x
						if (Math.abs(sum) >= 120) { stackBox.go(sum > 0 ? 1 : -1); sum = 0 }
					}
				}
				// page dots down the right edge: at most seven, the current one larger, smaller towards ends with more
				Item {
					id: dots
					visible: Isle.stack.length > 1
					x: parent.width + 4; width: 8
					height: current.item ? current.item.height : 96
					readonly property int count: Isle.stack.length
					property real pos: stackBox.at
					Behavior on pos { NumberAnimation { duration: Theme.motion ? 320 : 0; easing.type: Easing.OutQuint } }
					readonly property real centre: count <= 7 ? (count - 1) / 2 : Math.max(3, Math.min(count - 4, pos))
					Repeater {
						model: dots.count
						Rectangle {
							required property int index
							readonly property real from: Math.abs(index - dots.centre)
							readonly property real shrink: dots.count <= 7 || !(index < dots.centre ? dots.centre > 3.01 : dots.centre < dots.count - 4.01) ? 1 : Math.max(0, Math.min(1, 1 - (from - 1) * 0.32))
							readonly property real size: from > 3.5 ? 0 : shrink * Math.min(1, Math.max(0, 4 - from))
							readonly property real here: Math.max(0, 1 - Math.abs(index - dots.pos))
							visible: size > 0.05
							width: (3.6 + 1.4 * here) * size; height: width; radius: width / 2
							x: 4 - width / 2; y: dots.height / 2 + (index - dots.centre) * 7.5 - height / 2
							color: Qt.rgba(1, 1, 1, 0.35 + 0.65 * here)
							MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: stackBox.jump(parent.index) }
						}
					}
				}
			}

			Loader { id: bar; readonly property bool wanted: Isle.view === "" && Isle.on("island-tabbar") && Isle.tabs.length > 1; width: parent.width; active: !Isle.classic && wanted; visible: active; sourceComponent: tabBar }

			// ---- the tab ----
			Loader {
				id: tabBody
				width: parent.width
				active: Isle.view === ""
				visible: active
				sourceComponent: ({ alerts: alertsTab, clipboard: clipTab, timer: focusTab, files: filesTab, apps: appsTab })[Isle.tab] || cardsTab
			}
		}
	}

	// ================= tab bar =================
	Component {
		id: tabBar
		Rectangle {
			height: 36; radius: 18; color: Qt.rgba(1, 1, 1, 0.08)
			ListView {
				id: tl
				anchors { fill: parent; margins: 4 }
				orientation: ListView.Horizontal; spacing: 2; clip: true
				model: Isle.tabs
				currentIndex: Isle.tabs.indexOf(Isle.tab)
				highlightMoveDuration: Theme.normal
				highlight: Rectangle { radius: 14; color: Qt.rgba(1, 1, 1, 0.2) }
				delegate: Item {
					id: td
					required property string modelData
					readonly property bool sel: Isle.tab === modelData
					readonly property bool labelled: sel || Isle.on("island-tab-labels", false)
					height: 28
					// A tab cut off by the edge of the bar fades out instead of showing half an icon.
					readonly property real inside: Math.max(0, Math.min(1, Math.min(x + width - tl.contentX, tl.contentX + tl.width - x) / Math.max(1, width)))
					opacity: inside * inside * inside
					width: labelled ? 34 + tt.implicitWidth + 8 : 34
					Behavior on width { enabled: Theme.motion; NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
					clip: true
					Ico { x: 9; anchors.verticalCenter: parent.verticalCenter; name: Isle.tabIcons[td.modelData]; size: 16; color: "#ffffff"; opacity: td.sel ? 1 : 0.6 }
					IslandText { id: tt; x: 31; anchors.verticalCenter: parent.verticalCenter; text: Isle.tabNames[td.modelData]; size: 12; bold: true; opacity: td.labelled ? 1 : 0 }
					Rectangle {
						visible: td.modelData === "alerts" && Isle.notes.length > 0 && !td.sel
						x: 22; y: 3; width: 7; height: 7; radius: 3.5; color: "#ff453a"
					}
					MouseArea { anchors.fill: parent; onClicked: Isle.tab = td.modelData }
				}
			}
			// The wheel moves along the tabs that do not fit (it would otherwise close the Island).
			MouseArea {
				anchors.fill: parent; acceptedButtons: Qt.NoButton
				onWheel: e => tl.contentX = Math.max(tl.originX, Math.min(tl.originX + Math.max(0, tl.contentWidth - tl.width), tl.contentX - (e.angleDelta.y + e.angleDelta.x) / 2))
			}
		}
	}

	// ================= tabs made of cards =================
	Component {
		id: cardsTab
		Column {
			spacing: 10
			Repeater {
				model: Isle.tabCards(Isle.tab)
				IslandCard { required property string modelData; cid: modelData; w: sheet.inner; pinnable: true }
			}
		}
	}

	// ================= alerts =================
	Component {
		id: alertsTab
		Column {
			id: al
			spacing: 8
			property var openGroups: ({})
			Item {
				width: parent.width; height: 22
				IslandText { anchors.verticalCenter: parent.verticalCenter; text: Isle.notes.length === 0 ? "No notifications" : "Notifications"; dim: true; size: 12; bold: true }
				Row {
					anchors { right: parent.right; verticalCenter: parent.verticalCenter }
					spacing: 6
					IslandButton { size: 22; label: Shell.doNotDisturb ? "Focus on" : "Focus"; lit: Shell.doNotDisturb; visible: Isle.on("island-dnd"); onClicked: Shell.doNotDisturb = !Shell.doNotDisturb }
					IslandButton { size: 22; label: "Clear"; visible: Isle.notes.length > 0; onClicked: { for (const n of Shell.notifications.slice()) n.dismiss() } }
				}
			}
			Repeater {
				model: Isle.noteGroups
				Column {
					id: grp
					required property var modelData
					readonly property bool stacked: Isle.on("island-notifs-stack") && modelData.items.length > 1 && !al.openGroups[modelData.app]
					width: al.width; spacing: 6
					Repeater {
						model: grp.stacked ? [grp.modelData.items[0]] : grp.modelData.items
						Item {
							id: nrow
							required property var modelData
							width: grp.width; height: nbody.implicitHeight + 20 + (grp.stacked ? 6 : 0)
							Rectangle { visible: grp.stacked; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } width: parent.width - 24; height: 20; radius: 14; color: Qt.rgba(1, 1, 1, 0.05) }
							Rectangle {
								id: ncard
								width: parent.width; height: nbody.implicitHeight + 20; radius: 16; color: Qt.rgba(1, 1, 1, nh.hovered ? 0.13 : 0.08)
								opacity: 1 - Math.min(1, Math.abs(x) / 220)
								HoverHandler { id: nh }
								IslandAvatar { id: nav; x: 10; y: 10; size: 34; note: nrow.modelData }
								// how many a closed stack stands for, on the corner of the icon
								Rectangle {
									visible: grp.stacked
									x: nav.x + nav.width - width + 6; y: nav.y - 4
									width: Math.max(16, count.implicitWidth + 8); height: 16; radius: 8; color: "#ff453a"
									IslandText { id: count; anchors.centerIn: parent; text: grp.modelData.items.length > 99 ? "99+" : grp.modelData.items.length; size: 10; bold: true }
								}
								Column {
									id: nbody
									anchors { left: nav.right; leftMargin: 10; right: parent.right; rightMargin: 12 }
									y: 10; spacing: 2
									Row {
										width: parent.width; spacing: 6
										IslandText { width: parent.width - napp.implicitWidth - 6; text: nrow.modelData.summary || nrow.modelData.appName; bold: true }
										IslandText { id: napp; text: Isle.timeOf(nrow.modelData); size: 11; dim: true }
									}
									IslandText { visible: text !== ""; width: parent.width; text: nrow.modelData.body ? (nrow.modelData.summary ? nrow.modelData.appName + ": " : "") + nrow.modelData.body : (nrow.modelData.summary ? nrow.modelData.appName : ""); size: 12; dim: true; wrapMode: Text.WordWrap; maximumLineCount: nh.hovered && Isle.on("island-quicklook") ? 6 : 2; textFormat: Text.PlainText }
									Row {
										visible: nh.hovered && Isle.on("island-quicklook")
										spacing: 6; topPadding: 4
										Repeater {
											model: nrow.modelData.actions.filter(a => a.identifier !== "default").slice(0, 3)
											IslandButton { required property var modelData; size: 24; label: modelData.text; onClicked: { modelData.invoke(); Isle.close() } }
										}
										IslandButton { visible: Isle.on("island-snooze"); size: 24; label: "Snooze 1 hour"; onClicked: Isle.snooze(nrow.modelData.appName) }
									}
								}
								TapHandler { onTapped: { if (grp.stacked) { const o = Object.assign({}, al.openGroups); o[grp.modelData.app] = true; al.openGroups = o } else { Isle.openNote(nrow.modelData); Isle.close() } } }
								DragHandler {
									target: ncard; yAxis.enabled: false
									onActiveChanged: if (!active) {
										if (Math.abs(ncard.x) > 110) { if (grp.stacked) { for (const n of grp.modelData.items.slice()) n.dismiss() } else nrow.modelData.dismiss() }
										else nback.restart()
									}
								}
								NumberAnimation { id: nback; target: ncard; property: "x"; to: 0; duration: Theme.normal; easing.type: Easing.OutCubic }
							}
						}
					}
				}
			}
		}
	}

	// ================= clipboard =================
	Component {
		id: clipTab
		Column {
			id: cl
			spacing: 6
			readonly property var rows: (Isle.on("island-clippins") ? Isle.pins.map(t => ({ text: t, pinned: true })) : []).concat(Isle.clips.filter(c => Isle.pins.indexOf(c.text) < 0)).slice(0, 14)
			IslandText { visible: cl.rows.length === 0; text: "What you copy shows here. Click one to copy it again."; dim: true; size: 12 }
			Repeater {
				model: cl.rows
				Rectangle {
					required property var modelData
					width: cl.width; height: 34; radius: 12; color: Qt.rgba(1, 1, 1, ca.containsMouse ? 0.14 : 0.08)
					MouseArea { id: ca; anchors.fill: parent; hoverEnabled: true; onClicked: { Isle.copy(parent.modelData.text); Isle.showToastLine("Copied") } }
					IslandText { x: 12; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.text.replace(/\s+/g, " "); size: 12 }
					IslandButton { visible: Isle.on("island-clippins"); anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } size: 26; quiet: true; icon: "pin"; filled: parent.modelData.pinned === true
						opacity: parent.modelData.pinned || ca.containsMouse ? 1 : 0.35; onClicked: Isle.pinClip(parent.modelData.text, !parent.modelData.pinned) }
				}
			}
			Row {
				spacing: 6
				IslandButton { size: 24; label: Isle.on("island-clipboard-paused", false) ? "Resume history" : "Pause history"; lit: Isle.on("island-clipboard-paused", false); onClicked: Prefs.setOpt("island-clipboard-paused", !Isle.on("island-clipboard-paused", false)) }
				IslandButton { visible: Isle.clips.length > 0; size: 24; label: "Clear history"; onClicked: Isle.clips = [] }
			}
		}
	}

	// ================= focus: Pomodoro, habits =================
	Component {
		id: focusTab
		Column {
			spacing: 10
			Rectangle {
				visible: Isle.on("island-pomodoro")
				width: parent.width; height: 96; radius: 18; color: Qt.rgba(1, 1, 1, 0.08)
				Item { id: pr; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 64; height: 64
					IslandRing { size: 64; line: 6; color: Isle.pomoBreak ? "#30d158" : "#ff453a"; value: 1 - Isle.pomoLeft / Math.max(1, Isle.pomoTotal) }
					Ico { anchors.centerIn: parent; name: "focus"; size: 22; color: "#ffffff" } }
				Column {
					anchors { left: pr.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
					IslandText { text: Isle.mmss(Isle.pomoLeft); size: 30; font.weight: Font.Light }
					IslandText { text: (Isle.pomoBreak ? "Break" : "Focus") + ", " + (Isle.day.focus || 0) + " min today"; dim: true; size: 12 }
				}
				Row {
					anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
					spacing: 8
					IslandButton { size: 38; icon: Isle.pomoRunning ? "pause" : "play"; filled: true; onClicked: Isle.pomoToggle() }
					IslandButton { size: 38; icon: "rotate"; onClicked: Isle.pomoReset() }
				}
			}
			IslandCard { visible: Isle.on("island-rings"); cid: "rings"; w: sheet.inner }
			Flow {
				width: parent.width; spacing: 8
				IslandButton { visible: Isle.on("island-water"); size: 30; label: "Drank a glass"; onClicked: { Isle.dayAdd("water", 1); Isle.lastWater = Date.now() } }
				IslandButton { visible: Isle.on("island-stand"); size: 30; label: "Stood up"; onClicked: { Isle.dayAdd("stand", 1); Isle.lastStand = Date.now() } }
				IslandButton { visible: Isle.on("island-dnd"); size: 30; label: "Do Not Disturb"; lit: Shell.doNotDisturb; onClicked: Shell.doNotDisturb = !Shell.doNotDisturb }
				IslandButton { visible: Isle.on("island-dnd"); size: 30; label: "1 hour"; onClicked: Extra.dnd(60) }
				IslandButton { visible: Isle.on("island-dnd"); size: 30; label: "Until tomorrow"; onClicked: Extra.dnd(-1) }
			}
		}
	}

	// ================= files shelf =================
	Component {
		id: filesTab
		Column {
			id: ft
			spacing: 10
			Rectangle {
				width: parent.width; height: Math.max(84, flow.implicitHeight + 24); radius: 18; color: Qt.rgba(1, 1, 1, 0.08)
				IslandText { visible: Isle.shelf.length === 0; anchors.centerIn: parent; text: "Drop files on the Island to keep them here"; dim: true }
				Flow {
					id: flow
					x: 12; y: 12; width: parent.width - 24; spacing: 8
					Repeater {
						model: Isle.shelf
						Rectangle {
							id: chip
							required property string modelData
							width: Math.min(190, cn.implicitWidth + 58); height: 30; radius: 15; color: Qt.rgba(1, 1, 1, 0.14)
							Ico { x: 9; anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 14; color: "#ffffff" }
							IslandText { id: cn; x: 28; width: parent.width - 54; anchors.verticalCenter: parent.verticalCenter; text: chip.modelData.split("/").pop(); size: 12 }
							MouseArea { anchors.fill: parent; onClicked: { Quickshell.execDetached(["wacos-open", chip.modelData]); Isle.close() } }
							IslandButton { anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } size: 24; quiet: true; icon: "x"; onClicked: Isle.unshelve(chip.modelData) }
						}
					}
				}
			}
			Flow {
				visible: Isle.shelf.length > 0 && Isle.on("island-actions")
				width: parent.width; spacing: 6
				Repeater {
					model: [{ k: "open", t: "Open" }, { k: "reveal", t: "Show in Files" }, { k: "zip", t: "Compress" }, { k: "path", t: "Copy path" }].concat(Isle.on("island-share") ? [{ k: "share", t: "Share" }] : []).concat([{ k: "trash", t: "Move to Bin" }, { k: "clear", t: "Clear" }])
					IslandButton { required property var modelData; size: 28; label: modelData.t; onClicked: Isle.dropAction(modelData.k) }
				}
			}
		}
	}

	// ================= pinned apps =================
	Component {
		id: appsTab
		Flow {
			spacing: 6
			// "island-pins": app names chosen for the Island; empty means the Dock's apps.
			readonly property var chosen: Isle.str("island-pins", "").split(",").map(s => s.trim()).filter(s => s !== "").map(n => Shell.entryFor(n) || DesktopEntries.heuristicLookup(n)).filter(e => !!e)
			Repeater {
				model: parent.chosen.length > 0 ? parent.chosen.map(e => ({ entry: e, own: true })) : Shell.dockApps.slice(0, 16)
				Item {
					id: app
					required property var modelData
					width: (sheet.inner - 18) / 4; height: 78
					Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(1, 1, 1, aa.containsMouse ? 0.12 : 0) }
					AppIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 8; size: 42; icon: app.modelData.entry ? app.modelData.entry.icon : "" }
					IslandText { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 } width: parent.width - 8; horizontalAlignment: Text.AlignHCenter; text: app.modelData.entry ? app.modelData.entry.name : ""; size: 11 }
					MouseArea { id: aa; anchors.fill: parent; hoverEnabled: true; onClicked: { if (app.modelData.own) Shell.start(app.modelData.entry); else Shell.activateApp(app.modelData); Isle.close() } }
				}
			}
		}
	}

	// ================= search =================
	Component {
		id: searchView
		Column {
			id: sv
			spacing: 8
			readonly property var hits: {
				const q = Isle.query.trim().toLowerCase(); if (q === "") return []
				return Shell.apps.filter(a => a.name.toLowerCase().indexOf(q) >= 0).sort((a, b) => a.name.toLowerCase().indexOf(q) - b.name.toLowerCase().indexOf(q)).slice(0, 6)
			}
			readonly property string sum: Isle.calc(Isle.query)
			property var files: []
			readonly property string term: Isle.query.trim()
			onTermChanged: seek.restart()
			Timer { id: seek; interval: 250; running: true; onTriggered: { find.running = false; if (sv.term.length >= 2) find.running = true; else sv.files = [] } }
			Process {
				id: find
				command: ["sh", "-c", 'cd "$HOME" && find Desktop Documents Downloads Pictures Music Videos -maxdepth 4 -not -path "*/.*" -iname "*$1*" -print 2>/dev/null | head -4', "sh", sv.term.replace(/[\\*?\[\]]/g, "")]
				stdout: StdioCollector { onStreamFinished: sv.files = text.trim() === "" ? [] : text.trim().split("\n") }
			}
			IslandField {
				width: parent.width; icon: "search"; hint: "Search apps, or type a sum"
				text: Isle.query
				onEdited: t => Isle.query = t
				onAccepted: { if (sv.hits.length > 0) { Shell.launch(sv.hits[0]); Isle.close() } else if (sv.files.length > 0) sv.openFile(sv.files[0]); else if (sv.sum !== "") Isle.copy(sv.sum) }
				Component.onCompleted: focusNow()
			}
			Rectangle {
				visible: sv.sum !== "" && sv.hits.length === 0
				width: parent.width; height: 44; radius: 14; color: Qt.rgba(1, 1, 1, 0.08)
				IslandText { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "= " + sv.sum; size: 18 }
			}
			Repeater {
				model: sv.hits
				Rectangle {
					required property var modelData
					required property int index
					width: sv.width; height: 40; radius: 12; color: Qt.rgba(1, 1, 1, ha.containsMouse || index === 0 ? 0.12 : 0)
					AppIcon { x: 8; anchors.verticalCenter: parent.verticalCenter; size: 28; icon: parent.modelData.icon }
					IslandText { x: 46; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.name }
					MouseArea { id: ha; anchors.fill: parent; hoverEnabled: true; onClicked: { Shell.launch(parent.modelData); Isle.close() } }
				}
			}
			function openFile(f) { Quickshell.execDetached(["sh", "-c", 'exec wacos-open "$HOME/$1"', "sh", f]); Isle.close() }
			Repeater {
				model: sv.files
				Rectangle {
					required property string modelData
					width: sv.width; height: 34; radius: 12; color: Qt.rgba(1, 1, 1, fa.containsMouse ? 0.12 : 0)
					Ico { x: 14; anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 16; color: "#ffffff" }
					IslandText { x: 46; width: parent.width - 56; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.split("/").pop(); size: 12 }
					MouseArea { id: fa; anchors.fill: parent; hoverEnabled: true; onClicked: sv.openFile(parent.modelData) }
				}
			}
			IslandText { visible: Isle.query.trim() !== "" && sv.hits.length === 0 && sv.files.length === 0 && sv.sum === ""; text: "Nothing found"; dim: true }
		}
	}

	// ================= edit: which cards, their order and colour =================
	Component {
		id: editView
		Column {
			id: ev
			spacing: 4
			readonly property var tints: ["none", "wallpaper", "blue", "green", "orange", "pink", "purple", "teal"]
			IslandText { width: parent.width; wrapMode: Text.WordWrap; dim: true; size: 12; text: "Turn cards on or off, move them up or down, and pick a colour. The order is the order of the Smart Stack." }
			Repeater {
				model: Isle.cardOrder
				Rectangle {
					id: er
					required property string modelData
					required property int index
					readonly property var def: Isle.cardDef(modelData)
					readonly property bool shown: Isle.cardsOff.indexOf(modelData) < 0
					width: ev.width; height: 36; radius: 12; color: Qt.rgba(1, 1, 1, 0.07)
					Rectangle {
						x: 8; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 20; radius: 10
						color: er.shown ? "#30d158" : Qt.rgba(1, 1, 1, 0.2)
						Behavior on color { ColorAnimation { duration: Theme.fast } }
						Rectangle { x: er.shown ? 16 : 2; y: 2; width: 16; height: 16; radius: 8; color: "#ffffff"; Behavior on x { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } } }
						MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Isle.setCardShown(er.modelData, !er.shown) }
					}
					IslandText { x: 52; width: 150; anchors.verticalCenter: parent.verticalCenter; text: er.def ? er.def.name : er.modelData; opacity: er.shown ? 1 : 0.5 }
					Rectangle {
						anchors { right: mv.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
						width: 20; height: 20; radius: 10
						readonly property string v: Isle.str("island-tint-" + er.modelData, "none")
						color: v === "none" ? Qt.rgba(1, 1, 1, 0.16) : v === "wallpaper" ? Theme.accent : Isle.tintValues[v]
						border { width: 1.5; color: Qt.rgba(1, 1, 1, 0.5) }
						MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: Prefs.setOpt("island-tint-" + er.modelData, ev.tints[(ev.tints.indexOf(parent.v) + 1) % ev.tints.length]) }
					}
					Row {
						id: mv
						anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
						spacing: 2
						IslandButton { size: 26; quiet: true; icon: "up"; opacity: er.index > 0 ? 1 : 0.3; onClicked: if (er.index > 0) Isle.moveCard(er.modelData, er.index - 1) }
						IslandButton { size: 26; quiet: true; icon: "down"; opacity: er.index < Isle.cardOrder.length - 1 ? 1 : 0.3; onClicked: Isle.moveCard(er.modelData, er.index + 1) }
					}
				}
			}
			Item { width: 1; height: 4 }
			IslandButton { size: 28; label: "Reset cards"; onClicked: Isle.resetCards() }
		}
	}
}
