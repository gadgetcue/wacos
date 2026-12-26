import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Battery, System, Network and Disk, PC Manager and Activity Monitor.
// Layouts follow MacDock (DesktopWidgetsDraw.cs, DeskBattery.cs, DeskMore.cs).
Family {
	id: fam
	tiles: ({ battery: battery, system: system, netdisk: netdisk, pcmanager: pcmanager, activitymon: activitymon })
	views: ({ battery: batteryView, system: systemView })

	function level(v) { return v <= 20 ? W.red : v <= 40 ? W.yellow : W.green }
	function load(v) { return v >= 90 ? W.red : v >= 70 ? W.orange : W.green }
	readonly property var kindIcon: ({ laptop: "laptop", earbuds: "headphones", headphones: "headphones", mouse: "mouse", keyboard: "keyboard", phone: "phone", gamepad: "games", watch: "clock", speaker: "vol", device: "bt" })

	// One figure with its name under it.
	component Stat: Item {
		property string name: ""
		property string value: ""
		property color tint: WidgetStore.ink
		property real px: 15
		height: px + 20
		T { width: parent.width; height: parent.px + 5; px: parent.px; bold: true; color: parent.tint; text: parent.value; font.features: ({ "tnum": 1 }) }
		T { y: parent.px + 5; width: parent.width; height: 14; px: 10.5; color: WidgetStore.dim; text: parent.name }
	}

	// ---------- Battery ----------
	// A device's ring. While it charges, the ring moves in the way chosen in Settings (battery-widget-fx).
	component Cell: Item {
		id: cell
		property var dev: ({})
		property bool named: false
		readonly property string fx: Theme.motion && dev.charging ? WidgetData.batteryFx : "off"
		readonly property color tint: dev.charging ? W.green : fam.level(dev.level || 0)
		property real phase: 0
		NumberAnimation on phase { running: cell.fx !== "off" && cell.visible; from: 0; to: 1; duration: cell.fx === "orbit" || cell.fx === "particles" || cell.fx === "sparks" ? 2600 : 2000; loops: Animation.Infinite }
		readonly property real side: Math.min(width, height - (named ? 34 : 18))
		Item {
			id: disc
			x: (cell.width - cell.side) / 2; width: cell.side; height: cell.side
			// glow: a soft light behind the ring
			Rectangle { visible: cell.fx === "glow"; anchors.centerIn: parent; width: parent.width * 1.18; height: width; radius: width / 2; color: "transparent"; border.width: parent.width * 0.09; border.color: cell.tint; opacity: 0.12 + 0.2 * Math.sin(cell.phase * Math.PI) }
			// ripples: rings that grow and fade
			Repeater {
				model: cell.fx === "ripples" ? 2 : 0
				Rectangle { required property int index; readonly property real p: (cell.phase + index * 0.5) % 1
					anchors.centerIn: parent; width: disc.width * (1 + 0.3 * p); height: width; radius: width / 2; color: "transparent"; border.width: 1.5; border.color: cell.tint; opacity: 0.5 * (1 - p) }
			}
			Ring {
				anchors.fill: parent; thick: width * 0.11; tint: cell.tint
				value: cell.fx === "refill" || cell.fx === "fill" ? (cell.dev.level || 0) / 100 * (cell.fx === "fill" ? 0.85 + 0.15 * cell.phase : Math.min(1, cell.phase * 1.35)) : (cell.dev.level || 0) / 100
				eased: cell.fx !== "refill" && cell.fx !== "fill"
				opacity: cell.fx === "pulse" ? 0.62 + 0.38 * Math.abs(Math.sin(cell.phase * Math.PI)) : cell.fx === "shimmer" ? 0.75 + 0.25 * Math.sin(cell.phase * 2 * Math.PI) : 1
			}
			// orbit, particles, sparks: dots that travel round the ring
			Repeater {
				model: cell.fx === "orbit" ? 1 : cell.fx === "particles" ? 3 : cell.fx === "sparks" ? 5 : 0
				Item {
					required property int index
					anchors.fill: parent
					rotation: 360 * ((cell.phase * (cell.fx === "sparks" ? 1 + index * 0.35 : 1) + index / (cell.fx === "particles" ? 3 : 5)) % 1)
					Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: disc.width * 0.055 - height / 2; width: cell.fx === "sparks" ? 3 : disc.width * 0.07; height: width; radius: width / 2; color: "#ffffff"; opacity: cell.fx === "sparks" ? 0.4 + 0.6 * ((cell.phase * 7 + index) % 1) : 0.9 }
				}
			}
			Ico { anchors.centerIn: parent; name: fam.kindIcon[cell.dev.kind] || "bt"; size: parent.width * 0.36; color: WidgetStore.ink }
			Ico { visible: cell.dev.charging === true; x: parent.width * 0.5 - width / 2; y: -height * 0.35; name: "power"; size: Math.max(10, parent.width * 0.2); color: W.green }
		}
		T { y: cell.side + 3; width: cell.width; height: 17; px: cell.side > 90 ? 16 : 13; bold: true; align: 1; text: (cell.dev.level || 0) + "%" }
		T { visible: cell.named; y: cell.side + 20; width: cell.width; height: 14; px: 10.5; align: 1; color: WidgetStore.dim; text: cell.dev.name || "" }
	}
	Component {
		id: battery
		Item {
			id: d
			readonly property var list: WidgetData.batteries
			readonly property int n: Math.min(list.length, fam.sz === 0 ? 1 : 4)
			// small: one ring; medium: up to four in a row; large: two by two with names
			Repeater {
				model: d.list.slice(0, d.n)
				Cell {
					required property var modelData
					required property int index
					readonly property int cols: fam.sz === 0 ? 1 : fam.sz === 1 ? Math.max(1, d.n) : 2
					readonly property real cw: (d.width - 24) / (fam.sz === 1 ? 4 : cols)
					readonly property real ch: fam.sz === 2 ? (d.height - 28) / 2 : d.height - 28
					x: 12 + (fam.sz === 1 ? (d.width - 24 - cw * d.n) / 2 : fam.sz === 2 && d.n === 1 ? cw / 2 : 0) + (index % cols) * cw + 6; y: 14 + Math.floor(index / cols) * ch + (fam.sz === 0 ? 4 : 0)
					width: cw - 12; height: ch - (fam.sz === 0 ? 6 : 4); dev: modelData; named: fam.sz !== 0
				}
			}
			Ico { visible: d.n === 0; x: (d.width - 34) / 2; y: d.height / 2 - 40; name: "power"; size: 34; color: WidgetStore.dim }
			Empty { visible: d.n === 0; y: d.height / 2 - 2; text: "No battery in this computer" }
		}
	}
	Component {
		id: batteryView
		Item {
			id: v
			readonly property var list: WidgetData.batteries
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Batteries" }
			T { x: 24; y: 50; width: 440; height: 18; px: 13; color: WidgetStore.dim; text: v.list.length === 0 ? "No battery in this computer" : v.list.length === 1 ? "This computer" : "This computer and " + (v.list.length - 1) + (v.list.length === 2 ? " device" : " devices") }
			Cell { visible: v.list.length > 0; x: (v.width - 190) / 2; y: 88; width: 190; height: 212; dev: v.list.length > 0 ? v.list[0] : ({}); named: true }
			Ico { visible: v.list.length === 0; x: (v.width - 64) / 2; y: 150; name: "power"; size: 64; color: WidgetStore.dim }
			ListView {
				x: 20; y: 316; width: v.width - 40; height: v.height - 316 - 16; clip: true
				model: v.list
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 46
					Ico { x: 8; y: 13; name: fam.kindIcon[modelData.kind] || "bt"; size: 20; color: WidgetStore.ink }
					T { x: 40; y: 5; width: parent.width - 150; height: 20; px: 14; bold: true; text: modelData.name }
					T { x: 40; y: 24; width: parent.width - 150; height: 16; px: 11.5; color: WidgetStore.dim; text: modelData.note }
					Bar { x: parent.width - 150; y: 20; width: 90; value: modelData.level / 100; tint: modelData.charging ? W.green : fam.level(modelData.level) }
					T { x: parent.width - 54; width: 46; height: 46; px: 14; bold: true; align: 2; text: modelData.level + "%" }
					Rectangle { x: 40; y: 45; width: parent.width - 40; height: 1; color: WidgetStore.hair }
				}
			}
		}
	}

	// ---------- System ----------
	Component {
		id: system
		Item {
			id: d
			readonly property real r: fam.sz === 2 ? 104 : fam.sz === 1 ? 86 : 62
			Head { visible: fam.sz !== 1; text: "System" }
			Ring { x: fam.sz === 0 ? 14 : fam.sz === 1 ? 20 : 40; y: fam.sz === 1 ? (d.height - d.r) / 2 - 8 : 44; width: d.r; height: d.r; value: Shell.cpu / 100; tint: fam.load(Shell.cpu); label: Math.round(Shell.cpu) + "%" }
			Ring { x: fam.sz === 0 ? d.width - 14 - d.r : fam.sz === 1 ? 124 : d.width - 40 - d.r; y: fam.sz === 1 ? (d.height - d.r) / 2 - 8 : 44; width: d.r; height: d.r; value: Shell.mem / 100; tint: W.blue; label: Math.round(Shell.mem) + "%" }
			T { x: fam.sz === 0 ? 14 : fam.sz === 1 ? 20 : 40; y: (fam.sz === 1 ? (d.height - d.r) / 2 - 8 : 44) + d.r + 5; width: d.r; height: 15; px: 11; align: 1; color: WidgetStore.dim; text: "CPU" }
			T { x: fam.sz === 0 ? d.width - 14 - d.r : fam.sz === 1 ? 124 : d.width - 40 - d.r; y: (fam.sz === 1 ? (d.height - d.r) / 2 - 8 : 44) + d.r + 5; width: d.r; height: 15; px: 11; align: 1; color: WidgetStore.dim; text: "Memory" }
			T { visible: fam.sz === 0; x: 14; y: d.height - 30; width: d.width - 28; height: 16; px: 11; align: 1; color: WidgetStore.dim; text: "↓ " + W.speed(WidgetData.down) + "  ↑ " + W.speed(WidgetData.up) }
			// medium: figures on the right
			Column {
				visible: fam.sz === 1; x: 228; y: 16; width: 104; spacing: 1
				Stat { width: 104; name: "Download"; value: W.speed(WidgetData.down); px: 13; tint: W.green }
				Stat { width: 104; name: "Upload"; value: W.speed(WidgetData.up); px: 13; tint: W.orange }
				Stat { width: 104; name: "Disk used"; value: WidgetData.disk + "%"; px: 13 }
			}
			// large: network graph and figures
			Graph { visible: fam.sz === 2; x: 18; y: 186; width: d.width - 36; height: 62; values: WidgetData.histDown; tint: W.green }
			Graph { visible: fam.sz === 2; x: 18; y: 186; width: d.width - 36; height: 62; values: WidgetData.histUp; tint: W.orange; cap: Math.max.apply(null, WidgetData.histDown.concat([1])) }
			Row {
				visible: fam.sz === 2; x: 18; y: 262; spacing: 8
				Stat { width: 96; name: "Download"; value: W.speed(WidgetData.down); px: 14; tint: W.green }
				Stat { width: 96; name: "Upload"; value: W.speed(WidgetData.up); px: 14; tint: W.orange }
				Stat { width: 96; name: "Disk used"; value: WidgetData.disk + "%"; px: 14 }
			}
			T { visible: fam.sz === 2; x: 18; y: d.height - 34; width: d.width - 36; height: 16; px: 11.5; color: WidgetStore.dim; text: "Up for " + WidgetData.uptimeText() }
		}
	}
	Component {
		id: systemView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: WidgetData.hostName }
			T { x: 24; y: 50; width: 300; height: 18; px: 13; color: WidgetStore.dim; text: "Up for " + WidgetData.uptimeText() }
			Pill { x: v.width - 164; y: 22; width: 140; height: 28; px: 12; text: "Activity Monitor"; onClicked: { WidgetData.app("activity"); fam.close() } }
			Repeater {
				model: [
					{ name: "Processor", value: Math.round(Shell.cpu) + "%", hist: WidgetData.histCpu, tint: fam.load(Shell.cpu), top: 100 },
					{ name: "Memory", value: Math.round(Shell.mem) + "%", hist: WidgetData.histMem, tint: W.blue, top: 100 },
					{ name: "Network", value: "↓ " + W.speed(WidgetData.down) + "   ↑ " + W.speed(WidgetData.up), hist: WidgetData.histDown, tint: W.green, top: 0 },
					{ name: "Disk", value: "Read " + W.speed(WidgetData.diskRead) + "   Write " + W.speed(WidgetData.diskWrite), hist: WidgetData.histWrite, tint: W.purple, top: 0 }
				]
				Item {
					required property var modelData
					required property int index
					x: 20; y: 84 + index * 92; width: v.width - 40; height: 84
					Rectangle { anchors.fill: parent; radius: 16; color: Qt.rgba(1, 1, 1, 0.07) }
					T { x: 14; y: 10; width: 150; height: 18; px: 13; bold: true; text: modelData.name }
					T { x: 14; y: 30; width: 190; height: 40; px: index < 2 ? 26 : 12.5; bold: index < 2; color: index < 2 ? WidgetStore.ink : WidgetStore.dim; text: modelData.value; wrapMode: Text.Wrap }
					Graph { x: 210; y: 12; width: parent.width - 224; height: 60; values: modelData.hist; tint: modelData.tint; cap: modelData.top }
				}
			}
			Row {
				x: 24; y: 84 + 4 * 92 + 6; spacing: 10
				Repeater {
					model: WidgetData.drives.slice(0, 3)
					Item {
						required property var modelData
						width: (v.width - 48 - 20) / 3; height: 40
						T { width: parent.width; height: 16; px: 12; bold: true; text: modelData.name }
						Bar { y: 20; width: parent.width; value: 1 - modelData.free / modelData.total; tint: 1 - modelData.free / modelData.total > 0.9 ? W.red : W.blue }
						T { y: 28; width: parent.width; height: 14; px: 10.5; color: WidgetStore.dim; text: W.gb(modelData.free) + " free of " + W.gb(modelData.total) }
					}
				}
			}
		}
	}

	// ---------- Network, Disk ----------
	Component {
		id: netdisk
		Item {
			id: d
			readonly property var drive: WidgetData.drives.length > 0 ? WidgetData.drives[0] : null
			Head { text: fam.sz === 0 ? "Network" : "Network, Disk" }
			Stat { x: 16; y: 36; width: fam.sz === 0 ? d.width - 32 : 150; name: "Download"; value: "↓ " + W.speed(WidgetData.down); tint: W.green; px: fam.sz === 0 ? 15 : 17 }
			Stat { x: fam.sz === 0 ? 16 : 180; y: fam.sz === 0 ? 74 : 36; width: 150; name: "Upload"; value: "↑ " + W.speed(WidgetData.up); tint: W.orange; px: fam.sz === 0 ? 15 : 17 }
			Graph { visible: fam.sz === 2; x: 16; y: 84; width: d.width - 32; height: 80; values: WidgetData.histDown; tint: W.green }
			Graph { visible: fam.sz === 2; x: 16; y: 84; width: d.width - 32; height: 80; values: WidgetData.histUp; tint: W.orange; cap: Math.max.apply(null, WidgetData.histDown.concat([1])) }
			// disk
			Item {
				x: 16; y: fam.sz === 2 ? 184 : fam.sz === 1 ? 92 : 116; width: d.width - 32; height: 40
				T { visible: fam.sz !== 0; width: parent.width / 2; height: 16; px: 12; bold: true; text: d.drive ? d.drive.name : "Disk" }
				T { visible: fam.sz !== 0; x: parent.width / 2; width: parent.width / 2; height: 16; px: 11.5; align: 2; color: WidgetStore.dim; text: d.drive ? W.gb(d.drive.free) + " free of " + W.gb(d.drive.total) : "" }
				Bar { y: fam.sz === 0 ? 4 : 22; width: parent.width; value: WidgetData.disk / 100; tint: WidgetData.disk > 90 ? W.red : W.blue }
				T { visible: fam.sz === 0; y: 14; width: parent.width; height: 16; px: 11; color: WidgetStore.dim; text: d.drive ? W.gb(d.drive.free) + " free" : "" }
			}
			Row {
				visible: fam.sz === 2; x: 16; y: 240; spacing: 12
				Stat { width: 150; name: "Disk read"; value: W.speed(WidgetData.diskRead); px: 15; tint: W.purple }
				Stat { width: 150; name: "Disk write"; value: W.speed(WidgetData.diskWrite); px: 15; tint: W.pink }
			}
			Graph { visible: fam.sz === 2; x: 16; y: 286; width: d.width - 32; height: 40; values: WidgetData.histWrite; tint: W.purple }
		}
	}

	// ---------- PC Manager ----------
	Component {
		id: pcmanager
		Item {
			id: d
			Head { text: "PC Manager" }
			Ring { visible: fam.sz !== 0; x: 18; y: fam.sz === 2 ? 42 : 36; width: fam.sz === 2 ? 120 : 64; height: width; value: Shell.mem / 100; tint: fam.load(Shell.mem); label: Math.round(Shell.mem) + "%" }
			T { visible: fam.sz !== 0; x: 18; y: fam.sz === 2 ? 168 : 102; width: fam.sz === 2 ? 120 : 64; height: 15; px: 11; align: 1; color: WidgetStore.dim; text: "Memory" }
			Item {
				x: fam.sz === 0 ? 16 : fam.sz === 2 ? 160 : 112; y: fam.sz === 0 ? 38 : 44; width: d.width - x - 16; height: 80
				T { visible: fam.sz === 0; width: parent.width; height: 16; px: 12; text: "Memory " + Math.round(Shell.mem) + "%" }
				Bar { visible: fam.sz === 0; y: 20; width: parent.width; value: Shell.mem / 100; tint: fam.load(Shell.mem) }
				T { y: fam.sz === 0 ? 34 : 0; width: parent.width; height: 16; px: 12; text: "Storage " + WidgetData.disk + "%" }
				Bar { y: fam.sz === 0 ? 54 : 20; width: parent.width; value: WidgetData.disk / 100; tint: WidgetData.disk > 90 ? W.red : W.blue }
				T { visible: fam.sz !== 0; y: 32; width: parent.width; height: 16; px: 11; color: WidgetStore.dim; text: WidgetData.drives.length > 0 ? W.gb(WidgetData.drives[0].free) + " free" : "" }
				T { visible: fam.sz === 2; y: 56; width: parent.width; height: 16; px: 12; text: "Processor " + Math.round(Shell.cpu) + "%" }
				Bar { visible: fam.sz === 2; y: 76; width: parent.width; value: Shell.cpu / 100; tint: fam.load(Shell.cpu) }
			}
			Graph { visible: fam.sz === 2; x: 18; y: 206; width: d.width - 36; height: 64; values: WidgetData.histMem; tint: W.blue; cap: 100 }
			T { visible: fam.sz !== 0; x: 16; y: d.height - 40; width: d.width - 130; height: 22; px: 11.5; color: WidgetStore.dim; text: WidgetData.cleanNote !== "" ? WidgetData.cleanNote : "Clears the thumbnail cache" }
			Pill { x: fam.sz === 0 ? 16 : d.width - 106; y: d.height - 44; width: fam.sz === 0 ? d.width - 32 : 90; height: 28; px: 12.5; primary: true; text: fam.sz === 0 && WidgetData.cleanNote !== "" ? WidgetData.cleanNote : "Free Up"; onClicked: WidgetData.freeUp() }
		}
	}

	// ---------- Activity Monitor ----------
	Component {
		id: activitymon
		Item {
			id: d
			readonly property var panes: [
				{ name: "CPU", value: Math.round(Shell.cpu) + "%", hist: WidgetData.histCpu, tint: W.green, top: 100 },
				{ name: "Memory", value: Math.round(Shell.mem) + "%", hist: WidgetData.histMem, tint: W.blue, top: 100 },
				{ name: "Network", value: W.speed(WidgetData.down), hist: WidgetData.histDown, tint: W.orange, top: 0 },
				{ name: "Disk", value: W.speed(WidgetData.diskWrite), hist: WidgetData.histWrite, tint: W.purple, top: 0 }
			]
			readonly property int cols: fam.sz === 0 ? 1 : 2
			readonly property int n: fam.sz === 0 ? 2 : fam.sz === 1 ? 2 : 4
			readonly property real cw: (d.width - 24) / cols
			readonly property real ch: (d.height - 24) / (n / cols)
			Repeater {
				model: d.panes.slice(0, d.n)
				Item {
					required property var modelData
					required property int index
					x: 12 + (index % d.cols) * d.cw; y: 12 + Math.floor(index / d.cols) * d.ch; width: d.cw; height: d.ch
					T { x: 6; y: 2; width: parent.width / 2; height: 16; px: 11.5; bold: true; color: modelData.tint; text: modelData.name }
					T { x: parent.width / 2 - 6; y: 2; width: parent.width / 2; height: 16; px: 11.5; align: 2; text: modelData.value }
					Graph { x: 6; y: 22; width: parent.width - 12; height: parent.height - 28; values: modelData.hist; tint: modelData.tint; cap: modelData.top }
				}
			}
		}
	}
}
