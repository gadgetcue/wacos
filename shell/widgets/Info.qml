import QtQuick
import ".."
import "../lib/Widgets.js" as W

// Favourites (the Web app's bookmarks) and Tips.
Family {
	id: fam
	tiles: ({ browser: favourites, tips: tips })
	views: ({ browser: favouritesView, tips: tipsView })

	function site(u) { const m = /^[a-z]+:\/\/([^\/]+)/i.exec(u); return m ? m[1].replace(/^www\./, "") : u }
	function tintOf(s) { let h = 0; for (let i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) % 360; return Qt.hsla(h / 360, 0.55, 0.5, 1) }
	component Mark: Item {
		id: mk
		property var b: ({})
		readonly property real disc: Math.min(width - 14, height - 20, 50)
		Rectangle {
			x: (mk.width - mk.disc) / 2; width: mk.disc; height: mk.disc; radius: mk.disc * 0.28; color: fam.tintOf(fam.site(mk.b.url || ""))
			scale: !WidgetStore.pressMotion ? 1 : ma.pressed ? 0.92 : ma.containsMouse ? 1.05 : 1
			Behavior on scale { enabled: WidgetStore.pressMotion; SpringAnimation { spring: 5; damping: 0.42; epsilon: 0.002 } }
			T { anchors.fill: parent; px: mk.disc * 0.46; bold: true; align: 1; color: "#ffffff"; text: (mk.b.name || fam.site(mk.b.url || "")).trim().charAt(0).toUpperCase() }
		}
		T { y: mk.disc + 3; width: mk.width; height: 15; px: 10.5; align: 1; color: WidgetStore.dim; text: mk.b.name || fam.site(mk.b.url || "") }
		MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: WidgetData.openUrl(mk.b.url) }
	}
	Component {
		id: favourites
		Item {
			id: d
			readonly property int cols: fam.sz === 0 ? 2 : 4
			readonly property int rows: fam.sz === 2 ? 4 : 2
			readonly property real cw: (d.width - 20) / cols
			readonly property real ch: (d.height - 20) / rows
			readonly property var list: WidgetData.bookmarks.slice(0, cols * rows)
			Repeater {
				model: d.list
				Mark { required property var modelData; required property int index; x: 10 + (index % d.cols) * d.cw; y: 14 + Math.floor(index / d.cols) * d.ch; width: d.cw; height: d.ch - 4; b: modelData }
			}
			Ico { visible: d.list.length === 0; x: (d.width - 30) / 2; y: d.height / 2 - 40; name: "web"; size: 30; color: WidgetStore.dim }
			Empty { visible: d.list.length === 0; y: d.height / 2 - 6; text: "Bookmarks from the Web app show here" }
		}
	}
	Component {
		id: favouritesView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; text: "Favourites" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: WidgetData.bookmarks.length + " bookmarks, " + WidgetData.readingList.length + " in the Reading List" }
			Pill { x: v.width - 124; y: 22; width: 100; height: 28; px: 12; text: "Open Web"; onClicked: { WidgetData.app("web"); fam.close() } }
			ListView {
				x: 16; y: 84; width: v.width - 32; height: v.height - 84 - 62; clip: true; spacing: 2
				model: WidgetData.bookmarks.concat(WidgetData.readingList)
				delegate: Item {
					required property var modelData
					width: ListView.view.width; height: 42
					Hit { anchors.fill: parent; radius: 10; onClicked: { WidgetData.openUrl(modelData.url); fam.close() } }
					Rectangle { x: 6; y: 8; width: 26; height: 26; radius: 7; color: fam.tintOf(fam.site(modelData.url))
						T { anchors.fill: parent; px: 13; bold: true; align: 1; color: "#ffffff"; text: (modelData.name || fam.site(modelData.url)).trim().charAt(0).toUpperCase() } }
					T { x: 42; y: 3; width: parent.width - 50; height: 20; px: 13.5; bold: true; text: modelData.name || fam.site(modelData.url) }
					T { x: 42; y: 22; width: parent.width - 50; height: 16; px: 11.5; color: WidgetStore.dim; text: fam.site(modelData.url) }
				}
			}
			Empty { visible: WidgetData.bookmarks.length + WidgetData.readingList.length === 0; y: 200; text: "Bookmarks from the Web app show here" }
			Field { x: 24; y: v.height - 54; width: v.width - 48; hint: "Search or enter a web address"; onAccepted: t => { t = t.trim(); if (t === "") return; WidgetData.openUrl(/^[a-z]+:\/\//i.test(t) ? t : /^[^\s]+\.[a-z]{2,}(\/.*)?$/i.test(t) ? "https://" + t : "https://duckduckgo.com/?q=" + encodeURIComponent(t)); fam.close() } }
		}
	}

	// ---------- Tips: one for each day, and the next on a click. The widget's own text is how far ahead it is. ----------
	readonly property int ahead: parseInt(conf) || 0
	readonly property int tipAt: (W.daysBetween(new Date(2026, 0, 1), WidgetData.now) % W.tips.length + W.tips.length + ahead) % W.tips.length
	Component {
		id: tips
		Item {
			id: d
			Head { text: "Tips"; color: W.yellow }
			Ico { x: d.width - 34; y: 10; name: "bulb"; size: 18; color: W.yellow }
			Para { x: 16; y: 38; width: d.width - 32; height: d.height - 38 - (fam.sz === 0 ? 14 : 48); px: fam.sz === 2 ? 17 : fam.sz === 1 ? 14 : 12.5; text: W.tips[fam.tipAt] }
			T { visible: fam.sz !== 0; x: 16; y: d.height - 38; width: 120; height: 22; px: 11.5; color: WidgetStore.dim; text: "Tip " + (fam.tipAt + 1) + " of " + W.tips.length }
			Pill { visible: fam.sz !== 0; x: d.width - 106; y: d.height - 42; width: 90; height: 28; px: 12; text: "Next Tip"; onClicked: fam.save(String(fam.ahead + 1)) }
		}
	}
	Component {
		id: tipsView
		Item {
			id: v
			T { x: 24; y: 20; width: 300; height: 30; px: 22; bold: true; color: W.yellow; text: "Tips" }
			T { x: 24; y: 50; width: 400; height: 18; px: 13; color: WidgetStore.dim; text: "Getting more from WacOS" }
			ListView {
				x: 20; y: 84; width: v.width - 40; height: v.height - 84 - 16; clip: true; spacing: 8
				model: W.tips
				delegate: Rectangle {
					required property string modelData
					required property int index
					width: ListView.view.width; height: body.implicitHeight + 24; radius: 16
					color: Qt.rgba(1, 1, 1, index === fam.tipAt ? 0.14 : 0.07)
					T { x: 14; y: 12; width: 26; height: 18; px: 13; bold: true; color: W.yellow; text: index + 1 }
					Text { id: body; x: 42; y: 12; width: parent.width - 58; wrapMode: Text.Wrap; color: WidgetStore.ink; font.family: Theme.font; font.weight: Font.Medium; font.pixelSize: 14; lineHeight: 1.15; text: modelData }
				}
			}
		}
	}
}
