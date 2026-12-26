import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "lib/Sun.js" as Sun

// Settings > Wallpaper and its pages: the picture in use, one row of pictures per collection with "Show All",
// colours, the options, auto change, the online gallery, moving wallpapers, where downloads go, and credits.
ColumnLayout {
	id: wp
	property string page: "wallpaper"
	property var host: null     // the Settings window: go(page), dropdown
	property Item area: null    // where pop-up lists are placed
	spacing: 0
	Component.onCompleted: Walls.load()

	// ---------- shared by every tile ----------
	property string openGroup: ""   // the one collection showing every picture
	property string note: ""        // one line about the last thing that went wrong
	function isSelected(it) {
		const p = Walls.parts
		if (it.kind === "still") return Walls.kind === "still" && p[2] === it.ref.light
		if (it.kind === "day") return Walls.kind === "day" && p[3] === it.ref.refs[1]
		if (it.kind === "clip") return Walls.kind === "aerial" && p[2] === it.ref.file
		if (it.kind === "online") return Walls.kind === "online" && p[2] === it.ref.file
		return false
	}
	function stateOf(it) {
		if (it.kind === "still") return it.ref.builtin ? "ready" : Walls.groupState(it.ref.files)
		if (it.kind === "day") return it.ref.builtin ? "ready" : Walls.groupState(it.ref.files)
		if (it.kind === "clip") return Walls.clipState(it.ref)
		return "ready"
	}
	function percentOf(it) {
		if (it.kind === "clip") return Walls.clipPercent(it.ref)
		return it.ref.files ? Walls.groupPercent(it.ref.files) : 0
	}
	function picturesOf(it) {
		if (it.kind === "still") return [Walls.tileOf(it.ref.light, it.ref.files[0])]
		if (it.kind === "day") return it.ref.refs.map((r, i) => Walls.tileOf(r, it.ref.files[i]))
		if (it.kind === "clip") return [Walls.clipStill(it.ref)]
		if (it.kind === "online") return ["file://" + Walls.dlRoot + "/online/" + it.ref.file]
		return []
	}
	function press(it) {
		wp.note = ""
		if (it.kind === "add") { adder.open(); return }
		const s = stateOf(it)
		if (it.kind === "clip") {
			if (s === "ready") Walls.useClip(it.ref)
			else if (s === "busy" || s === "queued") Walls.cancelClip(it.ref)
			else Walls.fetchClip(it.ref)
			return
		}
		if (it.kind === "online") { Walls.useOnline(it.ref); return }
		if (s === "ready") { if (it.kind === "day") Walls.useDaySet(it.ref); else Walls.useStill(it.ref) }
		else if (s === "busy" || s === "queued") Walls.cancel(it.ref.files.map(r => r.file))
		else Walls.fetchRows(it.ref.files)
	}
	// Right click: what else can be done with this picture.
	function menuFor(it, item) {
		if (!host || !area || it.kind === "add") return
		const s = stateOf(it), opts = []
		const row = it.ref.files && it.ref.files.length > 0 ? it.ref.files[0] : null
		if (s === "ready") opts.push(["use", "Set as Wallpaper"])
		else if (s === "busy" || s === "queued") opts.push(["stop", "Stop Download"])
		else opts.push(["get", s === "paused" ? "Resume Download" : "Download"])
		if (!it.ref.builtin && s !== "none" && !isSelected(it)) opts.push(["delete", "Delete Download"])
		if (row && row.page) opts.push(["page", "Open Photographer's Page"])
		if (it.kind === "online" && it.ref.page) opts.push(["opage", "Open Source Page"])
		const at = item.mapToItem(area, 20, 60)
		host.dropdown = { x: at.x, y: at.y, width: 210, options: opts, value: null, choose: v => {
			if (v === "use" || v === "stop" || v === "get") press(it)
			else if (v === "page") Shell.run(["xdg-open", row.page])
			else if (v === "opage") Shell.run(["xdg-open", it.ref.page])
			else if (v === "delete") { if (it.kind === "clip") Walls.removeClip(it.ref); else if (it.kind === "online") Walls.removeOnline(it.ref); else Walls.removeRows(it.ref.files) }
		} }
	}
	function firstError(items) {
		for (const it of items) {
			if (it.kind === "clip") { const e = Walls.clipError(it.ref); if (e) return it.ref.name + ": " + e; continue }
			for (const r of (it.ref.files || [])) { const j = Walls.jobOf(r.file); if (j && j.error) return it.ref.name + ": " + j.error }
		}
		return ""
	}
	function megabytes(rows) { let n = 0; for (const r of rows) n += r.bytes; return Math.max(1, Math.round(n / 1048576)) + " MB" }
	function missingRows(items) { const out = []; for (const it of items) for (const r of (it.ref.files || [])) if (Walls.have.photos[r.file] !== true) out.push(r); return out }

	// One collection: a heading, then a row of tiles that scrolls sideways, or every tile after "Show All".
	component Strip: ColumnLayout {
		id: strip
		property string title: ""
		property var items: []
		readonly property bool open: wp.openGroup === title
		Layout.fillWidth: true
		spacing: 0
		visible: items.length > 0
		SetBits.Head {
			title: strip.title
			more: strip.items.length > 4 ? (strip.open ? "Show Less" : "Show All (" + strip.items.length + ")") : ""
			onMoreClicked: wp.openGroup = strip.open ? "" : strip.title
		}
		// Download or remove the whole collection, only while it is open.
		SetBits.Group {
			visible: strip.open && (missing.length > 0 || removable.length > 0)
			Layout.topMargin: 4
			readonly property var missing: strip.open ? wp.missingRows(strip.items) : []
			readonly property var removable: strip.open ? strip.items.filter(it => it.ref.files && !it.ref.builtin && !wp.isSelected(it) && wp.stateOf(it) !== "none") : []
			readonly property bool running: missing.some(r => { const j = Walls.jobOf(r.file); return j !== null && j.state !== "failed" })
			SetBits.Row {
				first: true; link: true; visible: parent.parent.missing.length > 0
				label: parent.parent.running ? "Cancel downloads" : "Download all"
				value: parent.parent.running ? parent.parent.missing.length + " left" : parent.parent.missing.length + " pictures, " + wp.megabytes(parent.parent.missing)
				onClicked: { if (parent.parent.running) Walls.cancel(parent.parent.missing.map(r => r.file)); else Walls.fetchRows(parent.parent.missing) }
			}
			SetBits.Row {
				first: parent.parent.missing.length === 0; link: true; visible: parent.parent.removable.length > 0
				label: "Delete downloads"
				value: parent.parent.removable.length + " not in use"
				onClicked: { const rows = []; for (const it of parent.parent.removable) for (const r of it.ref.files) rows.push(r); Walls.removeRows(rows) }
			}
		}
		ListView {
			visible: !strip.open
			Layout.fillWidth: true
			Layout.topMargin: 6
			implicitHeight: 128
			orientation: ListView.Horizontal
			spacing: 12
			clip: true
			boundsBehavior: Flickable.StopAtBounds
			model: strip.open ? [] : strip.items
			delegate: tileOne
		}
		Flow {
			visible: strip.open
			Layout.fillWidth: true
			Layout.topMargin: 6
			spacing: 12
			Repeater { model: strip.open ? strip.items : []; delegate: tileOne }
		}
		SetBits.Note { visible: text.length > 0; text: wp.firstError(strip.items); color: "#ff9f0a" }
	}
	Component {
		id: tileOne
		WallTile {
			id: t
			required property var modelData
			title: modelData.title
			add: modelData.kind === "add"
			clip: modelData.kind === "clip"
			tag: modelData.kind === "clip" ? modelData.ref.source : ""
			plate: modelData.kind === "clip" ? modelData.ref.time : "day"
			pictures: wp.picturesOf(modelData)
			state_: modelData.kind === "add" ? "ready" : wp.stateOf(modelData)
			percent: wp.percentOf(modelData)
			selected: wp.isSelected(modelData)
			onClicked: wp.press(modelData)
			onMenu: wp.menuFor(modelData, t)
			// its small picture is fetched the first time it comes into view
			Component.onCompleted: if (modelData.ref && modelData.ref.files) for (const r of modelData.ref.files) if (r && !Walls.hasRef("p:" + r.file)) Walls.wantPreview(r)
		}
	}
	function asItems(kind, list) { return list.map(o => ({ kind: kind, title: o.name || o.title, ref: o })) }
	function categories(list) { const seen = []; for (const o of list) if (seen.indexOf(o.category) < 0) seen.push(o.category); return seen }

	// Adding one of the person's own pictures.
	Loader {
		id: adder
		active: false
		function open() { if (active && item) item.open(); else active = true }
		source: "WallPicker.qml"
		onLoaded: { item.picked.connect(path => Walls.useFile(path)); item.open() }
		onStatusChanged: if (status === Loader.Error) wp.note = "Type the picture's path under Your Photos instead: the file chooser isn't available."
	}

	// ================= the main page =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			// ----- the picture in use -----
			RowLayout {
				Layout.fillWidth: true
				spacing: 16
				Rectangle {
					Layout.preferredWidth: 180; Layout.preferredHeight: 112
					Layout.alignment: Qt.AlignTop
					radius: 8; clip: true
					color: Walls.now.colour
					Image {
						anchors.fill: parent
						source: Walls.still
						fillMode: Image.PreserveAspectCrop
						sourceSize.width: 360; sourceSize.height: 224
						asynchronous: true
					}
					Rectangle { anchors.fill: parent; radius: 8; color: "transparent"; border { width: 1; color: Theme.line } }
				}
				ColumnLayout {
					Layout.fillWidth: true
					spacing: 8
					SetBits.Group {
						Layout.topMargin: 0
						SetBits.Row {
							first: true
							label: Walls.name
							detail: Walls.kind === "day" ? "Changes through the day" : Walls.kind === "aerial" ? (Walls.aerialWanted ? "Moving wallpaper" : "Moving wallpapers are off: showing its first frame") : Walls.kind === "colour" ? "Colour" : (Walls.parts[3] ? "Light and dark" : "")
							SetBits.Pick {
								host: wp.host; area: wp.area
								options: [["fill", "Fill Screen"], ["fit", "Fit to Screen"], ["stretch", "Stretch to Fill Screen"], ["centre", "Centre"], ["tile", "Tile"]]
								value: Walls.fill
								onPicked: v => Prefs.setOpt("wallpaper-fill", v)
							}
						}
						SetBits.Row {
							label: "Show on all displays"
							value: Quickshell.screens.length > 1 ? Quickshell.screens.length + " displays" : "One display"
						}
					}
					RowLayout {
						Layout.alignment: Qt.AlignRight
						spacing: 8
						SetBits.Button { text: "Screen Saver…"; onClicked: wp.host.go("screensaver") }
						SetBits.Button { text: "Clock Appearance…"; onClicked: wp.host.go("menubar") }
					}
				}
			}
			SetBits.Note { visible: text.length > 0; text: wp.note; color: "#ff9f0a" }

			// ----- pictures that ship with WacOS -----
			Strip { title: "WacOS"; items: wp.asItems("still", Walls.builtinStills) }
			Strip { title: "Dynamic: WacOS"; items: wp.asItems("day", Walls.builtinDaySets) }
			// ----- places photographed at four moments of the day -----
			Repeater {
				model: wp.categories(Walls.daySets)
				Strip { required property string modelData; title: "Dynamic: " + modelData; items: wp.asItems("day", Walls.daySets.filter(s => s.category === modelData)) }
			}
			// ----- the person's own -----
			Strip { title: "Your Photos"; items: [{ kind: "add", title: "Add Photo…", ref: {} }].concat(wp.asItems("online", Walls.have.online)) }
			// ----- moving wallpapers -----
			Repeater {
				model: Walls.aerialWanted ? Walls.clipCategories : []
				Strip {
					required property string modelData
					title: "Live: " + modelData
					items: wp.asItems("clip", Walls.clips.filter(c => c.category === modelData))
				}
			}
			// ----- photographs by scene -----
			Repeater {
				model: wp.categories(Walls.stills)
				Strip {
					required property string modelData
					title: Walls.aerialWanted && Walls.clipCategories.indexOf(modelData) >= 0 ? modelData + " Pictures" : modelData
					items: wp.asItems("still", Walls.stills.filter(s => s.category === modelData))
				}
			}

			// ----- colours -----
			SetBits.Head { title: "Colours" }
			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 6
				spacing: 10
				Repeater {
					model: ["auto", "custom", "#000000", "#5e5ca8", "#14a3c7", "#d96070", "#3a47ce", "#f9d5c2", "#f2dcc0", "#8e8e93", "#2e7d4f", "#c9822b", "#7a2e3a", "#1f3a5f"]
					Rectangle {
						id: dot
						required property string modelData
						readonly property bool special: modelData === "auto" || modelData === "custom"
						width: 44; height: 44; radius: 22
						color: special ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.8)) : modelData
						border { width: Walls.kind === "colour" && Walls.parts[2] === modelData ? 3 : 1; color: Walls.kind === "colour" && Walls.parts[2] === modelData ? Theme.accent : Theme.line }
						scale: dma.pressed ? 0.94 : 1
						Behavior on scale { NumberAnimation { duration: Theme.fast; easing.type: Easing.OutCubic } }
						Ico { anchors.centerIn: parent; visible: dot.special; name: dot.modelData === "auto" ? "rotate" : "plus"; size: 20; stroke: 1.9; color: Theme.text2 }
						MouseArea {
							id: dma; anchors.fill: parent
							onClicked: {
								if (dot.modelData === "auto") wp.host.go("wallpaper-auto")
								else if (dot.modelData === "custom") custom.visible = !custom.visible
								else Walls.useColour(dot.modelData)
							}
						}
					}
				}
			}
			SetBits.Group {
				id: custom
				visible: false
				SetBits.Row {
					first: true; label: "Your colour"; detail: "Six letters and digits, such as 1F3A5F."
					Rectangle { width: 26; height: 26; radius: 13; color: /^#?[0-9a-fA-F]{6}$/.test(hex.text) ? "#" + hex.text.replace("#", "") : "transparent"; border { width: 1; color: Theme.line } }
					SetBits.Field { id: hex; width: 110; hint: "1F3A5F"; onDone: t => { if (/^#?[0-9a-fA-F]{6}$/.test(t)) Walls.useColour("#" + t.replace("#", "").toLowerCase()) } }
				}
			}

			// ----- options -----
			SetBits.Group {
				title: "Options"
				SetBits.Row {
					first: true; label: "Wallpaper changes with"
					SetBits.Pick {
						host: wp.host; area: wp.area
						options: [["time", "Time of day"], ["system", "Light and dark appearance"], ["fixed", "Nothing (fixed)"]]
						value: Walls.mode
						onPicked: v => Walls.setMode(v)
					}
				}
				SetBits.Row {
					visible: Walls.mode === "fixed"; label: "Appearance"
					SetBits.Pick {
						host: wp.host; area: wp.area
						options: [["light", "Light"], ["dark", "Dark"]]
						value: Prefs.opt("wallpaper-look", "light")
						onPicked: v => Prefs.setOpt("wallpaper-look", v)
					}
				}
				SetBits.Row {
					visible: Walls.mode === "time"; label: "City"; detail: "Empty: worked out from the time zone."
					SetBits.Field { text: String(Prefs.opt("wallpaper-city", "")); hint: "New Delhi"; onDone: t => Prefs.setOpt("wallpaper-city", t.trim()) }
				}
				SetBits.Row {
					id: dayRow
					visible: Walls.mode === "time"
					property real hour: Walls.previewHour >= 0 ? Walls.previewHour : new Date().getHours() + new Date().getMinutes() / 60
					label: "Preview the day  " + ("0" + Math.floor(hour)).slice(-2) + ":" + ("0" + Math.floor((hour % 1) * 60)).slice(-2)
					SetBits.Slider { value: dayRow.hour / 24; onMoved: v => Walls.previewDay(Math.min(23.99, v * 24)) }
				}
				SetBits.Row {
					label: "Moving wallpapers"; detail: "Videos from Apple, Amazon and two film makers, each fetched from its maker's own server when you press it."
					SetBits.Switch { on: Walls.aerialWanted; onToggled: v => { Prefs.setOpt("wallpaper-aerial", v); if (!v) for (const c of Walls.clips) Walls.cancelClip(c) } }
				}
				SetBits.Row {
					label: "Pause moving wallpapers on battery"; detail: "They always stand still while a window covers the desktop."
					SetBits.Switch { on: Walls.pauseWanted; onToggled: v => Prefs.setOpt("wallpaper-pause", v) }
				}
				SetBits.Row {
					label: "Show small previews"; detail: "Fetches a small copy of each picture that isn't downloaded yet, as it comes into view."
					SetBits.Switch { on: Walls.previewsWanted; onToggled: v => Prefs.setOpt("wallpaper-previews", v) }
				}
				SetBits.Row {
					label: "Desktop right-click menu"
					SetBits.Switch { on: Prefs.opt("desk-menu", true) !== false; onToggled: v => Prefs.setOpt("desk-menu", v) }
				}
			}
			SetBits.Note {
				visible: Walls.mode === "time"
				text: { const p = Sun.place(Walls.city), t = Sun.times(new Date(), p); return p.name + ": sunrise " + Sun.clock(t.rise) + ", noon " + Sun.clock(t.noon) + ", sunset " + Sun.clock(t.set) + "." }
			}
			SetBits.Group {
				SetBits.Row { first: true; link: true; label: "Auto change"; value: Walls.autoOn ? (Walls.autoEvery === 0 ? "At sign-in and wake" : "Every " + (Walls.intervals.find(i => i[0] === Walls.autoEvery) || [0, "hour"])[1].toLowerCase()) : "Off"; onClicked: wp.host.go("wallpaper-auto") }
				SetBits.Row { link: true; label: "Online gallery"; value: Walls.have.online.length > 0 ? Walls.have.online.length + " saved" : ""; onClicked: wp.host.go("wallpaper-online") }
				SetBits.Row { link: true; label: "Moving wallpaper downloads"; onClicked: wp.host.go("wallpaper-aerial") }
				SetBits.Row { link: true; label: "Download location"; value: String(Prefs.opt("wallpaper-download-dir", "")).length === 0 ? "Default" : (Walls.have.reachable ? Walls.dlRoot : "Offline"); onClicked: wp.host.go("wallpaper-location") }
				SetBits.Row { link: true; label: "Credits"; onClicked: wp.host.go("wallpaper-credits") }
			}
		}
	}

	// ================= auto change =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper-auto"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row {
					first: true; label: "Change the wallpaper automatically"
					SetBits.Switch { on: Walls.autoOn; onToggled: v => { Prefs.setOpt("wallpaper-auto", v); if (v) { Walls.stamp(); Walls.scan() } } }
				}
				SetBits.Row {
					label: "Every"
					SetBits.Pick { host: wp.host; area: wp.area; options: Walls.intervals; value: Walls.autoEvery; onPicked: v => { Prefs.setOpt("wallpaper-auto-every", v); Walls.stamp() } }
				}
				SetBits.Row {
					label: "Pictures"
					SetBits.Pick {
						host: wp.host; area: wp.area
						options: [["all", "All pictures"], ["builtin", "WacOS"], ["photos", "Photo Stills"], ["folder", "My folder"]]
						value: Prefs.opt("wallpaper-auto-source", "all")
						onPicked: v => { Prefs.setOpt("wallpaper-auto-source", v); Walls.folderFiles = [] }
					}
				}
				SetBits.Row {
					visible: Prefs.opt("wallpaper-auto-source", "all") === "folder"
					label: "Folder"; detail: "The full path of a folder of pictures."
					SetBits.Field { width: 260; text: String(Prefs.opt("wallpaper-auto-folder", "")); hint: Walls.home + "/Pictures"; onDone: t => { Prefs.setOpt("wallpaper-auto-folder", t.trim()); Walls.folderFiles = [] } }
				}
				SetBits.Row {
					label: "Order"
					SetBits.Pick { host: wp.host; area: wp.area; options: [["random", "Random"], ["order", "In order"]]; value: Prefs.opt("wallpaper-auto-order", "random"); onPicked: v => Prefs.setOpt("wallpaper-auto-order", v) }
				}
			}
			SetBits.Group {
				visible: Walls.mode !== "time"
				SetBits.Row {
					first: true; link: true; label: "Change now"
					value: Prefs.opt("wallpaper-auto-source", "all") === "folder" && Walls.folderFiles.length === 0 ? "" : Walls.pool().length + " pictures"
					onClicked: Walls.next()
				}
			}
			SetBits.Note { visible: Walls.mode === "time"; text: "Paused while the wallpaper follows the time of day." }
			SetBits.Note { text: "Uses pictures that are already on this computer. A change waits while an app fills the screen." }
		}
	}

	// ================= the online gallery =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper-online"
		visible: active
		sourceComponent: ColumnLayout {
			id: og
			spacing: 0
			readonly property bool wanted: Prefs.opt("wallpaper-online", false) === true
			readonly property var topics: [["landscape", "Landscapes"], ["mountain", "Mountains"], ["coast", "Coasts"], ["lake", "Lakes"], ["desert", "Deserts"], ["forest", "Forests"], ["night sky", "Night sky"], ["city dusk", "Cities at dusk"], ["waterfall", "Waterfalls"], ["river", "Rivers"], ["island", "Islands"], ["snow", "Snow"], ["autumn", "Autumn"], ["fog", "Fog"], ["sunset", "Sunsets"], ["aurora", "Aurora"], ["nebula", "Space"], ["flowers", "Flowers"], ["wildlife", "Wildlife"], ["bird", "Birds"], ["underwater", "Underwater"], ["macro", "Macro"], ["aerial view", "Aerial views"], ["architecture", "Architecture"], ["bridge", "Bridges"]]
			property string topic: "landscape"
			property var found: []
			property int next: 0
			property string status: ""
			property string saving: ""
			function browse(more) { if (!more) { found = []; next = 0 } status = "Looking…"; search.command = ["wacos-wallpaper", "commons", topic, String(next)]; search.running = true }
			Process {
				id: search
				stdout: StdioCollector {
					onStreamFinished: {
						try { const d = JSON.parse(text); og.found = og.found.concat(d.photos); og.next = d.next || 0; og.status = d.error || (og.found.length === 0 ? "Nothing found." : "") }
						catch (e) { og.status = "Couldn't read the answer." }
					}
				}
			}
			Process {
				id: saver
				property var photo: null
				stdout: SplitParser {
					onRead: line => {
						if (line.startsWith("E ")) og.status = line.slice(2)
						else if (line.startsWith("D ")) { Walls.useOnline({ title: saver.photo.title, file: line.slice(2).split("/").pop() }); Walls.scan(); og.status = "" }
					}
				}
				onExited: og.saving = ""
			}
			function select(p) {
				if (saving !== "") return
				saving = p.file; status = "Downloading " + p.title + "…"
				saver.photo = p
				saver.command = ["wacos-wallpaper", "commons-get", JSON.stringify(p), Walls.dlRoot + "/online"]
				saver.running = true
			}
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row {
					first: true; label: "Online gallery"; detail: "Featured photographs from Wikimedia Commons, all freely licensed. Nothing is contacted until you press Browse."
					SetBits.Switch { on: og.wanted; onToggled: v => Prefs.setOpt("wallpaper-online", v) }
				}
				SetBits.Row {
					visible: og.wanted; label: "Topic"
					SetBits.Pick { host: wp.host; area: wp.area; options: og.topics; value: og.topic; onPicked: v => { og.topic = v; og.found = []; og.next = 0 } }
					SetBits.Button { text: "Browse"; primary: true; onClicked: og.browse(false) }
				}
			}
			SetBits.Note { visible: text.length > 0; text: og.status }
			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 14
				spacing: 12
				visible: og.wanted
				Repeater {
					model: og.found
					WallTile {
						required property var modelData
						title: modelData.title
						pictures: [modelData.thumb]
						state_: og.saving === modelData.file ? "busy" : "none"
						percent: 30
						onClicked: og.select(modelData)
					}
				}
			}
			SetBits.Group {
				visible: og.wanted && og.next > 0
				SetBits.Row { first: true; link: true; label: "More"; onClicked: og.browse(true) }
			}
			Strip { title: "Saved"; items: wp.asItems("online", Walls.have.online) }
			SetBits.Note { text: "Press a picture to save its 3840-pixel copy and use it. Each picture's photographer and licence are kept beside it and listed under Credits." }
		}
	}

	// ================= moving wallpapers =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper-aerial"
		visible: active
		sourceComponent: ColumnLayout {
			id: ap
			spacing: 0
			property string category: "All"
			property string time: "any"
			property int shownCount: 12
			readonly property var list: Walls.clips.filter(c => (category === "All" || c.category === category) && (time === "any" || c.time === time))
				.map((c, i) => [Walls.clipReady(c) ? 0 : 1, i, c]).sort((a, b) => a[0] - b[0] || a[1] - b[1]).map(x => x[2])   // downloaded ones first
			function size(b) { return b < 1073741824 ? Math.round(b / 1048576) + " MB" : (b / 1073741824).toFixed(1) + " GB" }
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row {
					first: true; label: "Moving wallpapers"
					SetBits.Switch { on: Walls.aerialWanted; onToggled: v => { Prefs.setOpt("wallpaper-aerial", v); if (!v) for (const c of Walls.clips) Walls.cancelClip(c) } }
				}
				SetBits.Row {
					visible: Walls.aerialWanted; label: "Category"
					SetBits.Pick { host: wp.host; area: wp.area; options: [["All", "All"]].concat(Walls.clipCategories.map(c => [c, c])); value: ap.category; onPicked: v => { ap.category = v; ap.shownCount = 12 } }
				}
				SetBits.Row {
					visible: Walls.aerialWanted; label: "Time of day"
					SetBits.Pick { host: wp.host; area: wp.area; options: [["any", "Any time"], ["day", "Day"], ["night", "Night"], ["sunset", "Sunset"]]; value: ap.time; onPicked: v => { ap.time = v; ap.shownCount = 12 } }
				}
				SetBits.Row {
					visible: Walls.aerialWanted; label: "Storage limit"
					SetBits.Pick { host: wp.host; area: wp.area; options: [2, 5, 10, 20, 50].map(g => [g, g + " GB"]); value: Number(Prefs.opt("wallpaper-aerial-cap", 5)); onPicked: v => Prefs.setOpt("wallpaper-aerial-cap", v) }
				}
				SetBits.Row { visible: Walls.aerialWanted; label: "Storage used"; value: ap.size(Walls.have.aerialBytes) }
				SetBits.Row {
					visible: Walls.aerialWanted; label: "Memory saver"; detail: "Fetches and plays the lighter 1080p copy where the maker offers one (Apple's clips do): far less memory, slightly softer picture."
					SetBits.Switch { on: Walls.lighterClips; onToggled: v => Prefs.setOpt("wallpaper-aerial-saver", v) }
				}
			}
			SetBits.Note { visible: !Walls.aerialWanted; text: "Videos from Apple, Amazon and two film makers. Off: nothing is contacted." }
			SetBits.Note { visible: Walls.aerialWanted; text: ap.list.length + " of " + Walls.clips.length + " clips. A clip is between 100 MB and 1 GB. Apple's server is reached over plain HTTP, because its certificate names another host. A clip shows its own first frame once it is here." }
			Flow {
				Layout.fillWidth: true
				Layout.topMargin: 14
				spacing: 12
				visible: Walls.aerialWanted
				Repeater { model: wp.asItems("clip", ap.list.slice(0, ap.shownCount)); delegate: tileOne }
			}
			SetBits.Note { visible: text.length > 0; text: wp.firstError(wp.asItems("clip", ap.list.slice(0, ap.shownCount))); color: "#ff9f0a" }
			SetBits.Group {
				visible: Walls.aerialWanted && ap.list.length > ap.shownCount
				SetBits.Row { first: true; link: true; label: "More"; value: (ap.list.length - ap.shownCount) + " left"; onClicked: ap.shownCount += 12 }
			}
		}
	}

	// ================= where downloads go =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper-location"
		visible: active
		sourceComponent: ColumnLayout {
			spacing: 0
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row { first: true; label: "Downloads are kept in"; detail: Walls.dlRoot; value: Walls.have.reachable ? "" : "Offline" }
				SetBits.Row {
					label: "Another folder"; detail: "The full path of a folder on any drive. Empty: the default."
					SetBits.Field { width: 260; text: String(Prefs.opt("wallpaper-download-dir", "")); hint: Walls.defaultRoot; onDone: t => Prefs.setOpt("wallpaper-download-dir", t.trim().replace(/\/+$/, "")) }
				}
				SetBits.Row {
					visible: String(Prefs.opt("wallpaper-download-dir", "")).length > 0
					link: true; label: "Use the default folder"; onClicked: Prefs.setOpt("wallpaper-download-dir", "")
				}
			}
			SetBits.Note { text: "Photographs go into its photos folder, moving wallpapers into aerial, online gallery pictures into online. Pictures already downloaded stay where they are; move them yourself to keep using them." }
			SetBits.Note { visible: !Walls.have.reachable; color: "#ff9f0a"; text: "That folder can't be written to. Reconnect the drive or choose another folder." }
		}
	}

	// ================= credits =================
	Loader {
		Layout.fillWidth: true
		active: wp.page === "wallpaper-credits"
		visible: active
		sourceComponent: ColumnLayout {
			id: cr
			spacing: 0
			property string open: ""   // one group at a time: all of them open made a very tall page
			readonly property var groups: {
				const by = {}, order = []
				for (const r of Walls.credits) {
					const g = r.group === "day" ? "Time of day: " + Walls.themeOf(r.set) : "Stills: " + (r.set || "Featured")
					if (!by[g]) { by[g] = []; order.push(g) }
					by[g].push(r)
				}
				return order.sort().map(g => ({ name: g, rows: by[g] }))
			}
			SetBits.Group {
				Layout.topMargin: 0
				SetBits.Row { first: true; label: "WacOS and Dynamic: WacOS"; detail: "Drawn for WacOS by its own script (tools/wallpapers/gen.py). No photograph is used." }
			}
			Repeater {
				model: cr.groups
				ColumnLayout {
					id: cg
					required property var modelData
					Layout.fillWidth: true
					spacing: 0
					SetBits.Group {
						SetBits.Row { first: true; link: true; label: cg.modelData.name; value: cg.modelData.rows.length + " credits"; onClicked: cr.open = cr.open === cg.modelData.name ? "" : cg.modelData.name }
					}
					SetBits.Group {
						visible: cr.open === cg.modelData.name
						Layout.topMargin: 6
						Repeater {
							model: cr.open === cg.modelData.name ? cg.modelData.rows : []
							SetBits.Row {
								required property var modelData
								required property int index
								first: index === 0; link: modelData.page.startsWith("https://")
								label: modelData.group === "day" ? modelData.set + " " + ({ dawn: "dawn", noon: "midday", afternoon: "late afternoon", night: "night" })[modelData.moment] : modelData.title + (modelData.file.endsWith("-dark.jpg") ? " (dark)" : "")
								detail: modelData.by + "  ·  " + modelData.licence
								onClicked: Shell.run(["xdg-open", modelData.page])
							}
						}
					}
				}
			}
			SetBits.Group {
				visible: Walls.have.online.length > 0
				title: "Online gallery"
				Repeater {
					model: Walls.have.online
					SetBits.Row {
						required property var modelData
						required property int index
						first: index === 0; link: String(modelData.page).startsWith("https://")
						label: modelData.title; detail: modelData.by + "  ·  " + String(modelData.licence).replace(/ https?:\S+$/, "")
						onClicked: Shell.run(["xdg-open", modelData.page])
					}
				}
			}
			SetBits.Group {
				title: "Moving wallpapers"
				Repeater {
					model: ["Apple", "Amazon", "Jetson Creative", "Robin Fourcade"]
					SetBits.Row {
						required property string modelData
						required property int index
						first: index === 0
						label: modelData
						detail: Walls.clips.filter(c => c.source === modelData).length + " clips, each fetched from " + (modelData === "Apple" ? "Apple's" : modelData === "Amazon" ? "Amazon's" : "its maker's") + " own server. They belong to " + modelData + "."
					}
				}
			}
			SetBits.Group {
				title: "Licences"
				SetBits.Row { first: true; link: true; label: "Unsplash License"; value: "unsplash.com"; onClicked: Shell.run(["xdg-open", "https://unsplash.com/license"]) }
				SetBits.Row { link: true; label: "Creative Commons licences"; value: "creativecommons.org"; onClicked: Shell.run(["xdg-open", "https://creativecommons.org/licenses/"]) }
			}
		}
	}
}
