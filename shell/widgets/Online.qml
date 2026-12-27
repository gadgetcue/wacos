import QtQuick
import ".."
import "../lib/Widgets.js" as W

// News, Stocks, Gold Rate, Cricket and Mutual Funds. Each stays off, and asks the internet for nothing, until it is
// turned on here, in the gallery or in Settings. Layouts follow MacDock (DeskOnline.cs).
Family {
	id: fam
	tiles: ({ news: news, stocks: quotes, gold: quotes, cricket: cricket, funds: quotes })
	views: ({ news: feedView, stocks: feedView, gold: feedView, cricket: feedView, funds: feedView })
	readonly property var feed: WidgetData.feed(type)
	readonly property var rows: feed ? feed.rows : []
	readonly property string state: !feed ? "" : type === "funds" && WidgetData.fundList.length === 0 ? "Open this widget to add your funds" : feed.state
	readonly property var looks: ({ news: { tint: W.red, icon: "news" }, stocks: { tint: W.green, icon: "chart" }, gold: { tint: W.yellow, icon: "coin" }, cricket: { tint: W.teal, icon: "ball" }, funds: { tint: W.indigo, icon: "chart" } })
	readonly property var look: looks[type] || looks.news
	function pct(c) { return (c >= 0 ? "+" : "−") + Math.abs(c).toFixed(2) + "%" }
	function hue(c) { return c > 0.004 ? W.green : c < -0.004 ? W.red : WidgetStore.dim }
	function go(r) { if (r && r.url) WidgetData.openUrl(r.url) }

	// What every online tile shows while it has nothing: why, and the way to turn it on.
	component Idle: Item {
		id: idle
		visible: fam.state !== ""
		Ico { x: (idle.width - 28) / 2; y: idle.height / 2 - (fam.feed && !fam.feed.on ? 46 : 34); name: fam.look.icon; size: 28; color: WidgetStore.dim }
		T { x: 12; y: idle.height / 2 - (fam.feed && !fam.feed.on ? 14 : 2); width: idle.width - 24; height: 18; px: 12; align: 1; color: WidgetStore.dim; text: fam.state === "Off" ? "Uses the internet" : fam.state }
		Pill { visible: !!fam.feed && !fam.feed.on && WidgetData.netAllowed; x: (idle.width - 96) / 2; y: idle.height / 2 + 10; width: 96; height: 28; px: 12; primary: true; text: "Turn On"; onClicked: fam.feed.turnOn() }
	}
	component Top: Item {
		width: parent ? parent.width : 100; height: 34
		Head { text: fam.feed ? fam.feed.title : ""; color: fam.look.tint; width: parent.width - 100 }
		T { x: parent.width - 96; y: 12; width: 80; height: 18; px: 10.5; align: 2; color: WidgetStore.dim; text: fam.state === "" && fam.feed ? fam.feed.stamp : "" }
	}

	// ---------- Stocks, Gold and Funds: a name, a price and the change ----------
	Component {
		id: quotes
		Item {
			id: d
			readonly property int n: fam.sz === 2 ? 8 : fam.sz === 1 ? 6 : 3
			readonly property int cols: fam.sz === 1 ? 2 : 1
			readonly property var list: fam.state === "" ? fam.rows.slice(0, n) : []
			Top {}
			Idle { anchors.fill: parent }
			Repeater {
				model: d.list
				Item {
					required property var modelData
					required property int index
					readonly property real cw: (d.width - 28 - (d.cols - 1) * 14) / d.cols
					x: 14 + (index % d.cols) * (cw + 14); y: 36 + Math.floor(index / d.cols) * (fam.sz === 2 ? 37 : 39); width: cw; height: 36
					Hit { anchors.fill: parent; anchors.margins: -3; radius: 8; visible: !!modelData.url; onClicked: fam.go(modelData) }
					T { y: 1; width: parent.width * 0.5; height: 18; px: 12.5; bold: true; text: modelData.name }
					T { y: 18; width: parent.width * 0.5; height: 15; px: 10.5; color: WidgetStore.dim; text: modelData.sub || "" }
					T { x: parent.width * 0.5; y: 1; width: parent.width * 0.5; height: 18; px: 12.5; bold: true; align: 2; text: modelData.value; font.features: ({ "tnum": 1 }) }
					T { x: parent.width * 0.5; y: 18; width: parent.width * 0.5; height: 15; px: 10.5; bold: true; align: 2; color: fam.hue(modelData.change); text: fam.pct(modelData.change) }
				}
			}
		}
	}

	// ---------- News: headlines ----------
	Component {
		id: news
		Item {
			id: d
			readonly property var list: fam.state === "" ? fam.rows.slice(0, fam.sz === 2 ? 5 : fam.sz === 1 ? 2 : 2) : []
			Top {}
			Idle { anchors.fill: parent }
			Column {
				x: 12; y: 36; width: d.width - 24; spacing: 2
				Repeater {
					model: d.list
					Item {
						required property var modelData
						required property int index
						width: d.width - 24; height: fam.sz === 2 ? 58 : 56
						Hit { anchors.fill: parent; radius: 10; onClicked: fam.go(modelData) }
						T { x: 4; y: 3; width: parent.width - 8; height: 13; px: 10; bold: true; color: W.red; text: (modelData.sub || "").toUpperCase() }
						Para { x: 4; y: 17; width: parent.width - 8; height: parent.height - 20; px: fam.sz === 0 ? 11.5 : 12.5; bold: true; text: modelData.name }
					}
				}
			}
		}
	}

	// ---------- Cricket: one match on the small and medium tile, three on the large ----------
	Component {
		id: cricket
		Item {
			id: d
			readonly property var list: fam.state === "" ? fam.rows.slice(0, fam.sz === 2 ? 3 : 1) : []
			Top {}
			Idle { anchors.fill: parent }
			Column {
				x: 14; y: 36; width: d.width - 28; spacing: 4
				Repeater {
					model: d.list
					Item {
						required property var modelData
						width: d.width - 28; height: fam.sz === 2 ? 96 : 114
						Hit { anchors.fill: parent; anchors.margins: -3; radius: 10; onClicked: fam.go(modelData) }
						Rectangle { visible: modelData.change > 0; x: parent.width - 40; y: 2; width: 40; height: 16; radius: 8; color: W.red; T { anchors.fill: parent; px: 9.5; bold: true; align: 1; text: "LIVE" } }
						T { y: 1; width: parent.width - 46; height: 18; px: 11; bold: true; color: WidgetStore.dim; text: modelData.name }
						Repeater {
							model: String(modelData.value).split("\n").slice(0, 2)
							T { required property string modelData; required property int index; y: 22 + index * 22; width: parent.width; height: 22; px: 15; bold: true; text: modelData }
						}
						Para { y: 68; width: parent.width; height: fam.sz === 2 ? 26 : 40; px: 11; color: WidgetStore.dim; text: modelData.sub || "" }
					}
				}
			}
		}
	}

	// ---------- the large view of all five ----------
	Component {
		id: feedView
		Item {
			id: v
			readonly property bool funds: fam.type === "funds"
			readonly property real worth: fam.rows.reduce((t, r) => t + (r.worth || 0), 0)
			readonly property real invested: fam.rows.reduce((t, r) => t + (r.invested || 0), 0)
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: fam.look.tint; text: fam.feed ? fam.feed.title : "" }
			T { x: 24; y: 50; width: v.width - 48; height: 18; px: 13; color: WidgetStore.dim
				text: !fam.feed ? "" : !WidgetData.netAllowed ? "Internet features are off in Settings" : !fam.feed.on ? "Off. Turning it on asks " + fam.feed.source + " for the figures." : fam.feed.failed ? "Could not reach " + fam.feed.source : "From " + fam.feed.source + (fam.feed.stamp !== "" ? ", updated " + fam.feed.stamp : "") + (fam.type === "gold" ? ". Worked out from the world price, so close to a jeweller's rate, not the same." : "") }
			Row {
				x: v.width - 24 - width; y: 20; spacing: 8
				Pill { visible: !!fam.feed && fam.feed.live; width: 78; height: 28; px: 12; text: "Refresh"; onClicked: fam.feed.refresh(true) }
				Pill { visible: !!fam.feed && WidgetData.netAllowed; width: 78; height: 28; px: 12; primary: !!fam.feed && !fam.feed.on; text: fam.feed && fam.feed.on ? "Turn Off" : "Turn On"; onClicked: { if (fam.feed.on) fam.feed.turnOff(); else fam.feed.turnOn() } }
			}
			// funds: the total
			Rectangle { visible: v.funds && v.invested > 0; x: 20; y: 80; width: v.width - 40; height: 58; radius: 16; color: Qt.rgba(1, 1, 1, 0.07)
				T { x: 14; y: 8; width: 200; height: 16; px: 11.5; color: WidgetStore.dim; text: "Worth today" }
				T { x: 14; y: 26; width: 240; height: 24; px: 19; bold: true; text: "₹" + Math.round(v.worth).toLocaleString(Qt.locale("en_IN"), "f", 0) }
				T { x: parent.width - 214; y: 26; width: 200; height: 24; px: 14; bold: true; align: 2; color: fam.hue(v.worth - v.invested); text: v.invested > 0 ? fam.pct((v.worth - v.invested) / v.invested * 100) : "" } }
			ListView {
				id: lv
				x: 16; y: v.funds && v.invested > 0 ? 146 : 84; width: v.width - 32; height: v.height - y - (v.funds ? 104 : 54); clip: true; spacing: 2
				model: fam.feed && fam.feed.on ? fam.rows : []
				delegate: Item {
					required property var modelData
					readonly property bool story: fam.type === "news" || fam.type === "cricket"
					width: ListView.view.width; height: fam.type === "news" ? 58 : fam.type === "cricket" ? 92 : 46
					Hit { anchors.fill: parent; radius: 10; visible: !!modelData.url; onClicked: { fam.go(modelData); fam.close() } }
					T { visible: fam.type === "news"; x: 8; y: 5; width: parent.width - 16; height: 14; px: 10.5; bold: true; color: W.red; text: (modelData.sub || "").toUpperCase() }
					Para { visible: fam.type === "news"; x: 8; y: 20; width: parent.width - 16; height: 36; px: 13.5; bold: true; text: modelData.name }
					T { visible: fam.type === "cricket"; x: 8; y: 4; width: parent.width - 70; height: 16; px: 11.5; bold: true; color: WidgetStore.dim; text: modelData.name }
					Rectangle { visible: fam.type === "cricket" && modelData.change > 0; x: parent.width - 50; y: 4; width: 42; height: 16; radius: 8; color: W.red; T { anchors.fill: parent; px: 9.5; bold: true; align: 1; text: "LIVE" } }
					Text { visible: fam.type === "cricket"; x: 8; y: 22; width: parent.width - 16; color: WidgetStore.ink; font.family: Theme.font; font.pixelSize: 15; font.weight: Font.DemiBold; lineHeight: 1.15; text: modelData.value; maximumLineCount: 2; elide: Text.ElideRight }
					T { visible: fam.type === "cricket"; x: 8; y: 68; width: parent.width - 16; height: 18; px: 11.5; color: WidgetStore.dim; text: modelData.sub || "" }
					T { visible: !parent.story; x: 8; y: 4; width: parent.width * 0.55; height: 20; px: 14; bold: true; text: modelData.name }
					T { visible: !parent.story; x: 8; y: 24; width: parent.width * 0.55; height: 16; px: 11.5; color: WidgetStore.dim; text: modelData.sub || "" }
					T { visible: !parent.story; x: parent.width * 0.55; y: 4; width: parent.width * 0.45 - (v.funds ? 36 : 8); height: 20; px: 14; bold: true; align: 2; text: modelData.value }
					T { visible: !parent.story; x: parent.width * 0.55; y: 24; width: parent.width * 0.45 - (v.funds ? 36 : 8); height: 16; px: 11.5; bold: true; align: 2; color: fam.hue(modelData.change); text: fam.pct(modelData.change) }
				}
			}
			Empty { visible: lv.count === 0; y: 220; text: !fam.feed ? "" : !fam.feed.on ? "Nothing is fetched while this is off" : v.funds && WidgetData.fundList.length === 0 ? "Add a fund below: its AMFI scheme code, a name, your units and what you paid" : fam.feed.state }
			// funds: your own list
			Flow {
				visible: v.funds; x: 24; y: v.height - 98; width: v.width - 48; height: 36; spacing: 6; clip: true
				Repeater {
					model: WidgetData.fundList
					Rectangle {
						required property string modelData
						width: chip.implicitWidth + 40; height: 26; radius: 13; color: Qt.rgba(1, 1, 1, 0.1)
						T { id: chip; x: 12; height: 26; px: 11.5; text: modelData.split("|")[1] || modelData.split("|")[0]; elide: Text.ElideNone }
						Ico { x: parent.width - 20; y: 8; name: "x"; size: 10; color: WidgetStore.dim }
						MouseArea { anchors.fill: parent; onClicked: WidgetStore.setList("funds", WidgetData.fundList.filter(l => l !== modelData)) }
					}
				}
			}
			Field { visible: v.funds; x: 24; y: v.height - 54; width: v.width - 48; hint: "Scheme code, name, units, amount invested"
				onAccepted: t => { const p = t.split(",").map(s => s.trim()); if (/^\d+$/.test(p[0])) { WidgetStore.setList("funds", WidgetData.fundList.concat([p.slice(0, 4).join("|")])); if (fam.feed) fam.feed.refresh(true) } } }
			// how often it asks
			Row {
				visible: !v.funds && !!fam.feed && fam.feed.on; x: 24; y: v.height - 44; spacing: 8
				T { width: 96; height: 28; px: 12; color: WidgetStore.dim; text: "Refresh every" }
				Repeater {
					model: fam.feed ? fam.feed.choices : []
					Pill { required property int modelData; width: 64; height: 28; px: 12; primary: fam.feed.minutes === modelData; text: modelData >= 60 ? modelData / 60 + " h" : modelData + " min"; onClicked: Prefs.setOpt("net-" + fam.type + "-every", modelData) }
				}
			}
		}
	}
}
