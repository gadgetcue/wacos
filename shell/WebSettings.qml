import QtQuick
import Quickshell

// Web Settings, a sheet over the window with Safari's panes: General, Tabs, Search, Privacy,
// Websites and Advanced.
Rectangle {
	id: st
	required property var win
	readonly property var store: win.store
	property string pane: "general"
	anchors.fill: parent
	visible: opacity > 0
	opacity: win.settingsOpen ? 1 : 0
	color: Qt.rgba(0, 0, 0, 0.3)
	Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
	MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onClicked: win.settingsOpen = false; onWheel: w => w.accepted = true }

	component Row2: Item {
		id: r
		property string label
		property string note: ""
		default property alias control: slot.data
		width: parent ? parent.width : 0; height: Math.max(44, words.height + 16)
		Column {
			id: words
			x: 14; width: parent.width - slot.childrenRect.width - 44; anchors.verticalCenter: parent.verticalCenter; spacing: 2
			Text { width: parent.width; wrapMode: Text.Wrap; text: r.label; color: Theme.text; font { family: Theme.font; pixelSize: 13 } }
			Text { visible: r.note !== ""; width: parent.width; wrapMode: Text.Wrap; text: r.note; color: Theme.text2; font { family: Theme.font; pixelSize: 11 } }
		}
		Item { id: slot; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
		Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14 } height: 1; color: Theme.line; opacity: 0.6 }
	}
	component Card: Rectangle {
		default property alias rows: inner.data
		width: parent ? parent.width : 0; height: inner.height; radius: 16; color: win.card; clip: true
		Column { id: inner; width: parent.width }
	}
	component Caption: Text { leftPadding: 14; topPadding: 14; bottomPadding: 6; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold; capitalization: Font.AllUppercase; letterSpacing: 0.4 } }
	component Flip: WToggle { property string key; on: st.store.opt(key); onToggled: v => st.store.setOpt(key, v) }
	component Pick: WSeg { property string key; value: st.store.opt(key); onPicked: v => st.store.setOpt(key, v) }
	component Btn: Rectangle {
		property string label
		property bool danger: false
		signal clicked()
		width: bl.implicitWidth + 28; height: 30; radius: 15; color: Theme.fill
		Text { id: bl; anchors.centerIn: parent; text: parent.label; color: parent.danger ? "#ff453a" : Theme.text; font { family: Theme.font; pixelSize: 13 } }
		MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
	}
	component Entry: Rectangle {
		property string key
		property string hint: ""
		width: 250; height: 30; radius: 15; color: Theme.fill; border { width: ti.activeFocus ? 2 : 0; color: Theme.accent }
		TextInput {
			id: ti
			anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
			color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; pixelSize: 13 }
			text: st.store.opt(parent.key)
			onEditingFinished: st.store.setOpt(parent.key, text.trim())
			Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hint; color: Theme.text2; font: parent.font }
		}
	}

	Rectangle {
		anchors.centerIn: parent
		width: Math.min(700, parent.width - 40); height: Math.min(600, parent.height - 40); radius: 24
		color: Theme.dark ? Qt.rgba(0.135, 0.14, 0.16, 0.995) : Qt.rgba(0.955, 0.955, 0.965, 0.995); border { width: 1; color: Theme.line }
		scale: win.settingsOpen ? 1 : 0.97
		Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
		WTool { x: 14; y: 14; size: 28; glyph: 11; icon: "x"; onClicked: win.settingsOpen = false }
		Row {
			id: tabsRow
			anchors.horizontalCenter: parent.horizontalCenter; y: 12; spacing: 4
			Repeater {
				model: [["general", "General", "general"], ["tabs", "Tabs", "tabs"], ["search", "Search", "search"], ["privacy", "Privacy", "hand"], ["websites", "Websites", "web"], ["advanced", "Advanced", "settings"]]
				Rectangle {
					id: tb
					required property var modelData
					readonly property bool lit: st.pane === modelData[0]
					width: 78; height: 54; radius: 14; color: lit ? Theme.fillStrong : tm.containsMouse ? Theme.fill : "transparent"
					WIco { anchors.horizontalCenter: parent.horizontalCenter; y: 8; name: tb.modelData[2]; size: 20; color: tb.lit ? Theme.accent : Theme.text2 }
					Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 } text: tb.modelData[1]; color: tb.lit ? Theme.accent : Theme.text2; font { family: Theme.font; pixelSize: 11; weight: tb.lit ? Font.DemiBold : Font.Normal } }
					MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { st.pane = tb.modelData[0]; flick.contentY = 0 } }
				}
			}
		}
		Flickable {
			id: flick
			anchors { fill: parent; topMargin: 76; leftMargin: 22; rightMargin: 22; bottomMargin: 16 }
			contentHeight: body.height + 10; clip: true
			Column {
				id: body
				width: parent.width

				Column {
					visible: st.pane === "general"; width: parent.width
					Caption { text: "Opening" }
					Card {
						Row2 { label: "New windows open with"; Pick { key: "newWindow"; model: [["start", "Start Page"], ["home", "Homepage"]] } }
						Row2 { label: "New tabs open with"; Pick { key: "newTab"; model: [["start", "Start Page"], ["home", "Homepage"]] } }
						Row2 { label: "Homepage"; Entry { key: "homepage"; hint: "https://example.com" } }
						Row2 { label: "Open the tabs from last time"; note: "When Web starts, bring back the tabs that were open when it was closed."; Flip { key: "restore" } }
					}
					Caption { text: "History and downloads" }
					Card {
						Row2 { label: "Remove history items"; Pick { key: "keepHistory"; model: [["day", "After a day"], ["week", "A week"], ["month", "A month"], ["year", "A year"], ["never", "Manually"]] } }
						Row2 { label: "Downloads are saved in"; note: st.store.home + "/Downloads"; Btn { label: "Show in Files"; onClicked: Quickshell.execDetached(["wacos-app", "files", st.store.home + "/Downloads"]) } }
						Row2 { label: "Default web browser"; note: "Links from other apps open in Web."; Btn { label: "Make Default"; onClicked: { Quickshell.execDetached(["xdg-settings", "set", "default-web-browser", "org.wacos.Web.desktop"]); win.say("Web is the default browser") } } }
					}
				}

				Column {
					visible: st.pane === "tabs"; width: parent.width
					Caption { text: "Tab layout" }
					Card {
						Row2 { label: "Layout"; note: "Separate keeps tabs in a bar under the toolbar. Compact puts them in the toolbar. Vertical lists them down the left side."; Pick { key: "layout"; model: [["separate", "Separate"], ["compact", "Compact"], ["vertical", "Vertical"]] } }
						Row2 { label: "Show titles in vertical tabs"; note: "Off shows icons only, which takes the least room."; Flip { key: "railWide" } }
						Row2 { label: "Always show the tab bar"; note: "In the Separate layout, also with a single tab."; Flip { key: "alwaysTabBar" } }
						Row2 { label: "Show website icons in tabs"; Flip { key: "tabIcons" } }
						Row2 { label: "Show the Favourites bar"; Flip { key: "favBar" } }
					}
					Caption { text: "Memory" }
					Card {
						Row2 { label: "Free the memory of unused tabs"; note: "A tab left alone for 15 minutes gives its memory back and reloads when you return. Tabs playing sound are left alone."; Flip { key: "sleepTabs" } }
					}
				}

				Column {
					visible: st.pane === "search"; width: parent.width
					Caption { text: "Search engine" }
					Card {
						Row2 { label: "Search with"; Pick { key: "engine"; model: Object.keys(st.store.engines).map(k => [k, k]) } }
						Row2 { label: "Include search engine suggestions"; note: "What you type in the address field is sent to the search engine as you type. Never in Private Browsing."; Flip { key: "suggest" } }
						Row2 { label: "Show the full website address"; Flip { key: "fullAddress" } }
					}
				}

				Column {
					visible: st.pane === "privacy"; width: parent.width
					Caption { text: "Tracking" }
					Card {
						Row2 { label: "Prevent cross-site tracking"; note: "Stops requests to " + "known advertising and tracking services when they come from another site's page."; Flip { key: "trackers" } }
						Row2 { label: "Ask websites not to track me"; note: "Sends the Global Privacy Control signal with every request."; Flip { key: "gpc" } }
						Row2 { label: "Block pop-up windows"; Flip { key: "popups" } }
						Row2 { label: "Use secure connections first"; note: "Opens the https version of a site when you type or follow a plain http address."; Flip { key: "httpsFirst" } }
					}
					Caption { text: "Website store" }
					Card {
						Row2 { label: "Cookies and website store"; Pick { key: "cookies"; model: [["keep", "Keep"], ["session", "Until Web quits"]] } }
						Row2 { label: "Remove all website store"; note: "Signs you out of websites and removes stored page files."; Btn { label: "Remove All"; danger: true; onClicked: { st.store.clearWebsiteData(); win.say("Website store removed") } } }
						Row2 { label: "History"; note: st.store.history.length + " pages remembered"; Btn { label: "Clear History…"; onClicked: { win.settingsOpen = false; win.pop = "clear" } } }
					}
					Caption { text: "Last seven days" }
					Card {
						Row2 { label: st.store.blockedWeek + " trackers stopped"; note: st.store.topTrackers.length > 0 ? "Seen most: " + st.store.topTrackers.map(t => t.name + " (" + t.n + ")").join(", ") : "None met yet." }
					}
				}

				Column {
					visible: st.pane === "websites"; width: parent.width
					Caption { text: "Appearance of pages" }
					Card {
						Row2 { label: "Adaptive Dark Mode"; note: "When WacOS is dark and a site only comes light: Ask shows a Try button in the address field, Always darkens every such site."; Pick { key: "dark"; model: [["off", "Off"], ["ask", "Ask"], ["always", "Always"]] } }
						Row2 {
							label: "Page zoom"; note: "For sites you have not set a zoom for."
							Pick { key: "zoom"; model: [[0.75, "75%"], [0.9, "90%"], [1.0, "100%"], [1.1, "110%"], [1.25, "125%"], [1.5, "150%"]] }
						}
					}
					Caption { text: "Media and permissions" }
					Card {
						Row2 { label: "Let videos and sound start on their own"; Flip { key: "autoplay" } }
						Row2 { label: "Camera, microphone, location and notifications"; note: "Sites ask each time they first need one; your answer is remembered for that site." }
					}
					Caption { visible: sitesCard.visible; text: "Sites with their own settings" }
					Card {
						id: sitesCard
						visible: Object.keys(st.store.sites).length > 0
						Repeater {
							model: Object.keys(st.store.sites)
							Row2 {
								required property string modelData
								readonly property var s: st.store.site(modelData)
								label: modelData
								note: [s.zoom ? "zoom " + Math.round(s.zoom * 100) + "%" : "", s.dark ? "dark version" : "", s.hidden ? s.hidden.length + " hidden items" : ""].filter(x => x !== "").join(", ")
								Btn { label: "Reset"; onClicked: { st.store.setSite(parent.parent.modelData, "zoom", undefined); st.store.setSite(parent.parent.modelData, "dark", undefined); st.store.setSite(parent.parent.modelData, "hidden", undefined) } }
							}
						}
					}
				}

				Column {
					visible: st.pane === "advanced"; width: parent.width
					Caption { text: "Advanced" }
					Card {
						Row2 { label: "Run JavaScript"; note: "Most sites need it."; Flip { key: "javascript" } }
						Row2 { label: "Show features for web developers"; note: "Adds Inspect Element to the page's right-click menu (Ctrl Alt I)."; Flip { key: "develop" } }
					}
					Caption { text: "About" }
					Card {
						Row2 { label: "Web for WacOS"; note: "Pages are drawn by the Chromium engine through Qt WebEngine. " + st.store.normal.httpUserAgent }
					}
				}
			}
		}
	}
}
