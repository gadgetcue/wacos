import QtQuick
import Quickshell
import QtWebEngine

// The panels that hang from the Web app's toolbar: the page menu, sharing, downloads,
// adding a bookmark, the privacy report of the page, and clearing history.
Item {
	id: panels
	required property var win
	readonly property var store: win.store
	readonly property var page: win.page
	readonly property var cur: win.cur
	anchors.fill: parent
	property string markWhere: "Favourites"
	property string markFolder: ""
	// Editing a saved bookmark starts from what was saved, so Save alone keeps its name and folder.
	function beginMark(title) {
		const fav = store.favs.find(b => b.u === cur.url), mark = store.marks.find(b => b.u === cur.url), had = fav || mark
		markName.text = had ? had.t : title
		markWhere = fav || !mark ? "Favourites" : "Bookmarks"
		markFolder = mark ? mark.f || "" : ""
	}
	property int clearRange: 0

	// a line of a panel: icon, words, and something on the right
	component Line: Rectangle {
		id: line
		property string icon
		property string label
		property string value: ""
		property bool dim: false
		property bool check: false
		signal clicked()
		width: parent ? parent.width : 0; height: 34; radius: 10
		color: lma.containsMouse && !dim ? Theme.fill : "transparent"
		opacity: dim ? 0.4 : 1
		Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; name: line.icon; size: 16; color: line.check ? Theme.accent : Theme.text }
		Text { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48 - val.implicitWidth; elide: Text.ElideRight; text: line.label; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		Text { id: val; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: line.value; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; onClicked: if (!line.dim) line.clicked() }
	}
	component Rule: Item { width: parent ? parent.width : 0; height: 9; Rectangle { anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.line } }
	component Head: Text { leftPadding: 10; topPadding: 4; bottomPadding: 6; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
	component Pill: Rectangle {
		property string label
		property bool primary: false
		signal clicked()
		width: pl.implicitWidth + 28; height: 30; radius: 15; color: primary ? Theme.accent : Theme.fill
		Text { id: pl; anchors.centerIn: parent; text: parent.label; color: parent.primary ? "#ffffff" : Theme.text; font { family: Theme.font; pixelSize: 13; weight: parent.primary ? Font.Bold : Font.Medium } }
		MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
	}

	// ---------- page menu ----------
	WPop {
		open: win.pop === "page"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 300; pad: 8
		Column {
			width: parent.width
			Line { icon: "reader"; label: panels.page && panels.page.readerOn ? "Hide Reader" : "Show Reader"; check: !!panels.page && panels.page.readerOn; dim: !panels.page || !panels.page.readerAvailable; value: "Ctrl Shift R"; onClicked: panels.page.toggleReader() }
			// Reader's look: paper, type and size
			Item {
				visible: !!panels.page && panels.page.readerOn
				width: parent.width; height: visible ? 84 : 0
				Row {
					x: 10; y: 4; spacing: 10
					Repeater {
						model: [["white", "#fbfbfd", "#1d1d1f"], ["sepia", "#f8f1e3", "#4f321c"], ["gray", "#4a4a4d", "#e3e3e6"], ["night", "#121214", "#b8b8bd"]]
						Rectangle {
							required property var modelData
							width: 30; height: 30; radius: 15; color: modelData[1]
							readonly property bool lit: (panels.store.opt("readerTheme") === "auto" ? (Theme.dark ? "night" : "white") : panels.store.opt("readerTheme")) === modelData[0]
							border { width: lit ? 2.5 : 0; color: Theme.accent }
							Text { anchors.centerIn: parent; text: "A"; color: parent.modelData[2]; font { family: Theme.font; pixelSize: 13; weight: Font.Bold } }
							MouseArea { anchors.fill: parent; onClicked: { panels.store.setOpt("readerTheme", parent.modelData[0]); panels.page.restyleReader() } }
						}
					}
				}
				WSeg { x: 10; y: 44; model: [["sans", "Sans"], ["serif", "Serif"], ["mono", "Mono"]]; value: panels.store.opt("readerFont"); onPicked: v => { panels.store.setOpt("readerFont", v); panels.page.restyleReader() } }
				Row {
					anchors { right: parent.right; rightMargin: 10 } y: 44; spacing: 4
					WTool { size: 30; glyph: 12; icon: "minus"; onClicked: { panels.store.setOpt("readerSize", Math.max(13, panels.store.opt("readerSize") - 1)); panels.page.restyleReader() } }
					WTool { size: 30; glyph: 14; icon: "plus"; onClicked: { panels.store.setOpt("readerSize", Math.min(32, panels.store.opt("readerSize") + 1)); panels.page.restyleReader() } }
				}
			}
			Line { icon: "eyeoff"; label: "Hide Distracting Items…"; dim: !panels.page; onClicked: { win.pop = ""; panels.page.startHiding(); win.say("Click anything on the page to hide it. Press Esc when done.") } }
			Line { visible: !!panels.page && (panels.store.site(panels.page.host).hidden || []).length > 0; height: visible ? 34 : 0; icon: "image"; label: "Show Hidden Items"; value: panels.page ? String((panels.store.site(panels.page.host).hidden || []).length) : ""; onClicked: { win.pop = ""; panels.page.showHidden() } }
			Line {
				icon: "translate"; dim: !panels.page
				label: panels.page && panels.page.translated !== "" ? "Translated to " + panels.store.languageName(panels.page.translated) : "Translate Page…"; check: !!panels.page && panels.page.translated !== ""
				onClicked: win.pop = "translate"
			}
			Line { visible: !!panels.page && panels.page.hasVideo; height: visible ? 34 : 0; icon: "pip"; label: "Enter Picture in Picture"; onClicked: { win.pop = ""; win.startPip(panels.page) } }
			Line {
				visible: Theme.dark; height: visible ? 34 : 0
				icon: "moon"; label: "Dark Version of This Site"; check: !!panels.page && panels.page.darkOn; value: panels.page && panels.page.darkOn ? "On" : "Off"; dim: !panels.page
				onClicked: panels.page.setDark(!panels.page.darkOn, true)
			}
			Rule {}
			Item {
				width: parent.width; height: 38
				Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "textsize"; size: 16 }
				Text { x: 38; anchors.verticalCenter: parent.verticalCenter; text: "Page Zoom"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
				Row {
					anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 4
					WTool { size: 28; glyph: 12; icon: "minus"; dim: !panels.page; onClicked: panels.page.setZoom(panels.page.view.zoomFactor - 0.1) }
					Rectangle {
						width: 54; height: 28; radius: 14; color: Theme.fill
						Text { anchors.centerIn: parent; text: panels.page ? Math.round(panels.page.view.zoomFactor * 100) + "%" : "100%"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						MouseArea { anchors.fill: parent; onClicked: if (panels.page) panels.page.setZoom(panels.store.opt("zoom")) }
					}
					WTool { size: 28; glyph: 14; icon: "plus"; dim: !panels.page; onClicked: panels.page.setZoom(panels.page.view.zoomFactor + 0.1) }
				}
			}
			Line { icon: "search"; label: "Find on Page…"; value: "Ctrl F"; dim: !panels.page; onClicked: { win.pop = ""; win.findOpen = true } }
			Rule {}
			Line { icon: "printer"; label: "Print…"; value: "Ctrl P"; dim: !panels.page; onClicked: { win.pop = ""; win.exportPdf(panels.page, true) } }
			Line { icon: "doc"; label: "Export as PDF"; dim: !panels.page; onClicked: { win.pop = ""; win.exportPdf(panels.page, false) } }
			Line { icon: "down"; label: "Save Page As…"; value: "Ctrl S"; dim: !panels.page; onClicked: { win.pop = ""; win.savePage() } }
			Rule {}
			Line { icon: panels.cur && panels.cur.muted ? "mute" : "vol"; label: panels.cur && panels.cur.muted ? "Unmute This Tab" : "Mute This Tab"; onClicked: panels.cur.muted = !panels.cur.muted }
			Line { icon: "shield"; label: "Privacy Report"; value: panels.page ? panels.page.trackers.length + " stopped" : ""; onClicked: { win.pop = "privacy" } }
			Line { icon: "settings"; label: "Web Settings…"; value: "Ctrl ,"; onClicked: { win.pop = ""; win.settingsOpen = true } }
		}
	}

	// ---------- share ----------
	WPop {
		open: win.pop === "share"; onClosed: win.pop = ""
		ax: win.popX + 17; ay: win.bar - 2; align: 1; panelWidth: 260; pad: 8
		Column {
			width: parent.width
			Line { icon: "link"; label: "Copy Link"; onClicked: { win.pop = ""; win.copy(panels.cur.url) } }
			Line { icon: "mail"; label: "Email Link"; onClicked: { win.pop = ""; Quickshell.execDetached(["xdg-open", "mailto:?subject=" + encodeURIComponent(panels.cur.title) + "&body=" + encodeURIComponent(panels.cur.url)]) } }
			Rule {}
			Line { icon: "glasses"; label: panels.cur && panels.store.inReading(panels.cur.url) ? "In Reading List" : "Add to Reading List"; dim: !!panels.cur && panels.store.inReading(panels.cur.url); value: "Ctrl Shift D"; onClicked: { win.pop = ""; win.addReading() } }
			Line { icon: "book"; label: "Add Bookmark…"; value: "Ctrl D"; onClicked: win.addBookmark() }
			Line { icon: "star"; label: panels.cur && panels.store.isFav(panels.cur.url) ? "In Favourites" : "Add to Favourites"; dim: !!panels.cur && panels.store.isFav(panels.cur.url); onClicked: { win.pop = ""; panels.store.addFav(panels.cur.title, panels.cur.url); win.say("Added to Favourites") } }
			Line { visible: win.appUrl === ""; height: visible ? 34 : 0; icon: "dock"; label: "Add to Dock"; onClicked: { win.addToDock(); win.pop = "" } }
			Rule {}
			Line { icon: "window"; label: "Open in New Window"; onClicked: { win.pop = ""; win.wantWindow({ urls: [panels.cur.url] }) } }
			Line { icon: "hand"; label: "Open in Private Window"; onClicked: { win.pop = ""; win.wantWindow({ priv: true, urls: [panels.cur.url] }) } }
		}
	}

	// ---------- downloads ----------
	WPop {
		open: win.pop === "downloads"; onClosed: win.pop = ""
		ax: win.popX + 17; ay: win.bar - 2; align: 1; panelWidth: 340; pad: 8
		Column {
			width: parent.width
			Item {
				width: parent.width; height: 34
				Head { text: "Downloads"; anchors.verticalCenter: parent.verticalCenter }
				Pill { anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } height: 26; label: "Clear"; onClicked: { panels.store.clearDownloads(); if (panels.store.downloads.length === 0) win.pop = "" } }
			}
			Repeater {
				model: panels.store.downloads
				Rectangle {
					id: dl
					required property var modelData
					readonly property bool going: modelData.state === WebEngineDownloadRequest.DownloadInProgress
					readonly property bool done: modelData.state === WebEngineDownloadRequest.DownloadCompleted
					readonly property string path: modelData.downloadDirectory + "/" + modelData.downloadFileName
					width: parent.width; height: 50; radius: 12; color: dma.containsMouse ? Theme.fill : "transparent"
					MouseArea { id: dma; anchors.fill: parent; hoverEnabled: true; onDoubleClicked: if (dl.done) Quickshell.execDetached(["xdg-open", dl.path]) }
					Ico { x: 10; anchors.verticalCenter: parent.verticalCenter; name: "doc"; size: 22; stroke: 1.4; color: Theme.text2 }
					Text { x: 42; y: 8; width: parent.width - 110; elide: Text.ElideMiddle; text: dl.modelData.downloadFileName; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					Rectangle {
						visible: dl.going; x: 42; y: 29; width: parent.width - 116; height: 4; radius: 2; color: Theme.fillStrong
						Rectangle { height: 4; radius: 2; color: Theme.accent; width: parent.width * (dl.modelData.totalBytes > 0 ? dl.modelData.receivedBytes / dl.modelData.totalBytes : 0.05) }
					}
					Text {
						x: 42; y: dl.going ? 35 : 27; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 10 }
						text: dl.going ? panels.store.size(dl.modelData.receivedBytes) + (dl.modelData.totalBytes > 0 ? " of " + panels.store.size(dl.modelData.totalBytes) : "") + (dl.modelData.isPaused ? " — paused" : "")
							: dl.done ? panels.store.size(dl.modelData.receivedBytes) : dl.modelData.state === WebEngineDownloadRequest.DownloadCancelled ? "Cancelled" : "Failed — " + dl.modelData.interruptReasonString
					}
					Row {
						anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 2
						WTool { visible: dl.going; size: 28; plain: true; glyph: 12; icon: dl.modelData.isPaused ? "play" : "pause"; onClicked: { if (dl.modelData.isPaused) dl.modelData.resume(); else dl.modelData.pause() } }
						WTool { visible: dl.going; size: 28; plain: true; glyph: 11; icon: "x"; onClicked: dl.modelData.cancel() }
						WTool { visible: dl.done; size: 28; plain: true; glyph: 14; icon: "search"; onClicked: { win.pop = ""; Quickshell.execDetached(["wacos-app", "files", dl.path]) } }
					}
				}
			}
			Text { visible: panels.store.downloads.length === 0; width: parent.width; height: 40; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: "No downloads"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		}
	}

	// ---------- add a bookmark ----------
	WPop {
		open: win.pop === "bookmark"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 340; pad: 14
		onOpenChanged: if (open) { markName.forceActiveFocus(); markName.selectAll() }
		Column {
			width: parent.width; spacing: 10
			Head { leftPadding: 0; text: panels.cur && panels.store.isMarked(panels.cur.url) ? "Edit Bookmark" : "Add Bookmark" }
			Rectangle {
				width: parent.width; height: 32; radius: 16; color: Theme.fill; border { width: markName.activeFocus ? 2 : 0; color: Theme.accent }
				TextInput { id: markName; anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true; color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } onAccepted: addMark.clicked() }
			}
			WSeg { model: [["Favourites", "Favourites", "star"], ["Bookmarks", "Bookmarks", "book"]]; value: panels.markWhere; onPicked: v => panels.markWhere = v }
			Flow {
				visible: panels.markWhere === "Bookmarks" && panels.store.folders.length > 0
				width: parent.width; spacing: 6
				Repeater {
					model: [""].concat(panels.store.folders)
					Rectangle {
						required property string modelData
						width: ft.implicitWidth + 22; height: 26; radius: 13; color: panels.markFolder === modelData ? Theme.accent : Theme.fill
						Text { id: ft; anchors.centerIn: parent; text: parent.modelData === "" ? "No Folder" : parent.modelData; color: panels.markFolder === parent.modelData ? "#ffffff" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
						MouseArea { anchors.fill: parent; onClicked: panels.markFolder = parent.modelData }
					}
				}
			}
			Row {
				anchors.right: parent.right; spacing: 8
				Pill { visible: !!panels.cur && panels.store.isMarked(panels.cur.url); label: "Remove"; onClicked: { panels.store.removeMark(panels.cur.url); win.pop = "" } }
				Pill { label: "Cancel"; onClicked: win.pop = "" }
				Pill {
					id: addMark; label: "Save"; primary: true
					onClicked: {
						const u = panels.cur.url
						panels.store.removeMark(u)
						if (panels.markWhere === "Favourites") panels.store.addFav(markName.text, u); else panels.store.addMark(markName.text, u, panels.markFolder)
						win.pop = ""; win.say("Bookmark saved")
					}
				}
			}
		}
	}

	// ---------- privacy report of the page ----------
	WPop {
		open: win.pop === "privacy"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 320; pad: 14
		Column {
			width: parent.width; spacing: 8
			Row {
				spacing: 12
				Rectangle { width: 44; height: 44; radius: 22; color: Theme.accent; Ico { anchors.centerIn: parent; name: "shield"; size: 22; color: "#ffffff" } }
				Column {
					anchors.verticalCenter: parent.verticalCenter
					Text { text: (panels.page ? panels.page.trackers.length : 0) + (panels.page && panels.page.trackers.length === 1 ? " tracker stopped" : " trackers stopped"); color: Theme.text; font { family: Theme.font; pixelSize: 16; weight: Font.ExtraBold } }
					Text { text: "on this page"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
				}
			}
			Text { width: parent.width; wrapMode: Text.Wrap; text: panels.store.opt("trackers") || win.priv ? "Web stops known trackers from following you from site to site." : "Tracker blocking is off. Turn on “Prevent cross-site tracking” in Settings, Privacy."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Column {
				width: parent.width
				Repeater {
					model: panels.page ? panels.page.trackers : []
					Item {
						required property string modelData
						width: parent.width; height: 26
						Ico { x: 2; anchors.verticalCenter: parent.verticalCenter; name: "eyeoff"; size: 14; color: Theme.text2 }
						Text { x: 26; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
					}
				}
			}
			Rule {}
			Text { text: panels.store.blockedWeek + " stopped in the last seven days"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
		}
	}

	// ---------- translate ----------
	WPop {
		id: trPop
		open: win.pop === "translate"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 300; pad: 8; maxHeight: Math.min(460, win.height - win.bar - 20)
		Column {
			width: parent.width
			Head { text: panels.page && panels.page.translating ? "Translating…" : "Translate Page" }
			Line { visible: !!panels.page && panels.page.translated !== ""; height: visible ? 34 : 0; icon: "reload"; label: "Show Original"; onClicked: { panels.page.showOriginal(); win.pop = "" } }
			Rule { visible: !!panels.page && panels.page.translated !== ""; height: visible ? 9 : 0 }
			Flickable {
				width: parent.width; height: Math.min(langs.height, trPop.maxHeight - 150); contentHeight: langs.height; clip: true
				Column {
					id: langs
					width: parent.width
					Repeater {
						// your own language first
						model: panels.store.languages.filter(l => l[0] === panels.store.myLanguage).concat(panels.store.languages.filter(l => l[0] !== panels.store.myLanguage))
						Line {
							required property var modelData
							icon: panels.page && panels.page.translated === modelData[0] ? "check" : "translate"; check: !!panels.page && panels.page.translated === modelData[0]
							label: modelData[1]
							onClicked: { panels.page.translate(modelData[0]); win.pop = "" }
						}
					}
				}
			}
			Rule {}
			Text { x: 10; width: parent.width - 20; bottomPadding: 6; wrapMode: Text.Wrap; text: "The page's text is sent to " + panels.store.trService + " to be translated. Choose the service in Web Settings."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		}
	}

	// ---------- saved passwords and AutoFill for this page ----------
	WPop {
		open: win.pop === "keys"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 300; pad: 8
		Column {
			width: parent.width
			Head { text: panels.page ? panels.page.host : "Passwords" }
			Repeater {
				model: panels.page && !win.priv ? panels.store.loginsFor(panels.page.host) : []
				Line { required property var modelData; icon: "key"; label: modelData.u || "(no name)"; value: "Fill"; onClicked: { win.pop = ""; panels.page.fillLogin(modelData.u) } }
			}
			Text { visible: !!panels.page && panels.store.loginsFor(panels.page.host).length === 0; x: 10; width: parent.width - 20; bottomPadding: 6; wrapMode: Text.Wrap; text: win.priv ? "Saved passwords are not offered in Private Browsing." : "No password saved for this website yet. Sign in and Web offers to save it."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Rule {}
			Line { icon: "lock"; label: "Suggest Strong Password"; dim: !panels.page || !panels.page.loginFields; onClicked: { win.pop = ""; panels.page.fillStrong() } }
			Line { icon: "person"; label: "AutoFill Contact Info"; dim: !panels.page || !panels.store.hasContact; onClicked: { win.pop = ""; panels.page.fillContact() } }
			Rule {}
			Line { icon: "general"; label: "Passwords…"; onClicked: { win.pop = ""; win.openSettings("passwords") } }
		}
	}

	// ---------- extensions ----------
	property var extPopup: null      // the extension whose own panel is showing
	WPop {
		open: win.pop === "ext"; onClosed: { win.pop = ""; panels.extPopup = null }
		ax: win.popX; ay: win.bar - 2; align: 1; panelWidth: panels.extPopup ? 400 : 300; pad: 8
		Column {
			width: parent.width
			visible: !panels.extPopup; height: visible ? implicitHeight : 0
			Head { text: "Extensions" }
			Repeater {
				model: win.pop === "ext" ? panels.store.extList : []
				Line {
					required property var modelData
					icon: "puzzle"; label: modelData.name; dim: !modelData.on; value: !modelData.on ? "Off" : modelData.popup !== "" ? "Open" : ""
					onClicked: { if (modelData.popup !== "") panels.extPopup = modelData }
				}
			}
			Text { visible: panels.store.extList.length === 0; x: 10; width: parent.width - 20; bottomPadding: 6; wrapMode: Text.Wrap; text: "No extensions yet."; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			Rule {}
			Line { icon: "general"; label: "Manage Extensions…"; onClicked: { win.pop = ""; win.openSettings("extensions") } }
		}
		Column {
			width: parent.width; visible: !!panels.extPopup; height: visible ? implicitHeight : 0; spacing: 6
			Item {
				width: parent.width; height: 30
				WTool { size: 28; plain: true; glyph: 14; icon: "back"; onClicked: panels.extPopup = null }
				Text { x: 34; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 40; elide: Text.ElideRight; text: panels.extPopup ? panels.extPopup.name : ""; color: Theme.text; font { family: Theme.font; pixelSize: 14; weight: Font.ExtraBold } }
			}
			Loader {
				width: parent.width; height: 460
				active: !!panels.extPopup && win.pop === "ext"
				sourceComponent: WebEngineView { profile: win.priv ? panels.store.secret : panels.store.normal; url: panels.extPopup ? panels.extPopup.popup : ""; backgroundColor: "#ffffff"; onWindowCloseRequested: { win.pop = ""; panels.extPopup = null }
					onNewWindowRequested: r => { win.newTab(r.requestedUrl.toString(), { next: true }); win.pop = ""; panels.extPopup = null } }
			}
		}
	}

	// ---------- profiles ----------
	WPop {
		open: win.pop === "profile"; onClosed: win.pop = ""
		ax: win.popX; ay: win.bar - 2; panelWidth: 280; pad: 8
		Column {
			width: parent.width
			Head { text: "Profiles" }
			Repeater {
				model: win.pop === "profile" ? panels.store.everyProfile : []
				Rectangle {
					id: pr
					required property var modelData
					width: parent.width; height: 34; radius: 10; color: pm.containsMouse ? Theme.fill : "transparent"
					Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: pr.modelData.color; Ico { anchors.centerIn: parent; name: "person"; size: 11; stroke: 2; color: "#ffffff" } }
					Text { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 130; elide: Text.ElideRight; text: pr.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 13; weight: pr.modelData.id === panels.store.pid ? Font.Bold : Font.Medium } }
					Text { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: "New Window"; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
					MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.pop = ""; win.wantWindow({ prof: pr.modelData.id }) } }
				}
			}
			Rule {}
			Line { icon: "general"; label: "Manage Profiles…"; onClicked: { win.pop = ""; win.openSettings("profiles") } }
		}
	}

	// ---------- clear history ----------
	WPop {
		open: win.pop === "clear"; onClosed: win.pop = ""
		ax: win.width / 2; ay: win.bar + 30; panelWidth: 360; pad: 16
		Column {
			width: parent.width; spacing: 12
			Head { leftPadding: 0; text: "Clear History" }
			Text { width: parent.width; wrapMode: Text.Wrap; text: "Clearing history removes the pages you visited" + (panels.clearRange === 3 ? ", recently closed tabs and stored page files." : " in that time."); color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 12 } }
			WSeg { model: [[0, "Last Hour"], [1, "Today"], [2, "Two Days"], [3, "All History"]]; value: panels.clearRange; onPicked: v => panels.clearRange = v }
			Row {
				anchors.right: parent.right; spacing: 8
				Pill { label: "Cancel"; onClicked: win.pop = "" }
				Pill {
					label: "Clear History"; primary: true
					onClicked: {
						const now = new Date(), midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
						panels.store.clearHistory([3600000, Date.now() - midnight, Date.now() - midnight + 86400000, 0][panels.clearRange])
						win.pop = ""; win.say("History cleared")
					}
				}
			}
		}
	}
}
