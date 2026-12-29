import QtQuick
import Quickshell

// Web Settings, a sheet over the window with Safari's panes: General, Tabs, Search, Privacy,
// Websites and Advanced.
Rectangle {
	id: st
	required property var win
	readonly property var store: win.store
	readonly property string pane: win.settingsPane
	property string shownPassword: ""      // "host user" of the password that is showing
	property string shownValue: ""
	onVisibleChanged: { shownPassword = ""; shownValue = ""; if (visible) store.checkKeyring(null) }
	// a field that keeps nothing itself: it hands what was typed to whoever uses it
	component Typed: Rectangle {
		id: ty
		property string hint: ""
		property string value: ""
		property bool secret: false
		readonly property alias text: tin.text
		signal done(string text)
		function clear() { tin.text = "" }
		width: 250; height: 30; radius: 15; color: Theme.fill; border { width: tin.activeFocus ? 2 : 0; color: Theme.accent }
		TextInput {
			id: tin
			anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
			color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
			echoMode: ty.secret ? TextInput.Password : TextInput.Normal
			text: ty.value
			onEditingFinished: ty.done(text)
			Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: ty.hint; color: Theme.text2; font: parent.font }
		}
	}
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
			Text { width: parent.width; wrapMode: Text.Wrap; text: r.label; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			Text { visible: r.note !== ""; width: parent.width; wrapMode: Text.Wrap; text: r.note; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 } }
		}
		Item { id: slot; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
		Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14 } height: 1; color: Theme.line; opacity: 0.6 }
	}
	component Card: Rectangle {
		default property alias rows: inner.data
		width: parent ? parent.width : 0; height: inner.height; radius: 16; color: win.card; clip: true
		Column { id: inner; width: parent.width }
	}
	component Caption: Text { leftPadding: 14; topPadding: 14; bottomPadding: 6; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.Bold; capitalization: Font.AllUppercase; letterSpacing: 0.4 } }
	component Flip: WToggle { property string key; on: st.store.opt(key); onToggled: v => st.store.setOpt(key, v) }
	component Pick: WSeg { property string key; value: st.store.opt(key); onPicked: v => st.store.setOpt(key, v) }
	component Btn: Rectangle {
		property string label
		property bool danger: false
		signal clicked()
		width: bl.implicitWidth + 28; height: 30; radius: 15; color: Theme.fill
		Text { id: bl; anchors.centerIn: parent; text: parent.label; color: parent.danger ? "#ff453a" : Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
		MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
	}
	component Entry: Rectangle {
		property string key
		property string hint: ""
		width: 250; height: 30; radius: 15; color: Theme.fill; border { width: ti.activeFocus ? 2 : 0; color: Theme.accent }
		TextInput {
			id: ti
			anchors { fill: parent; leftMargin: 14; rightMargin: 14 } verticalAlignment: TextInput.AlignVCenter; clip: true; selectByMouse: true
			color: Theme.text; selectionColor: Theme.accent; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 }
			text: st.store.opt(parent.key)
			onEditingFinished: st.store.setOpt(parent.key, text.trim())
			Text { visible: parent.text === ""; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.hint; color: Theme.text2; font: parent.font }
		}
	}

	Rectangle {
		anchors.centerIn: parent
		width: Math.min(800, parent.width - 40); height: Math.min(620, parent.height - 40); radius: 24
		color: Theme.dark ? Qt.rgba(0.135, 0.14, 0.16, 0.995) : Qt.rgba(0.955, 0.955, 0.965, 0.995)
		scale: win.settingsOpen ? 1 : 0.97
		Behavior on scale { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
		MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
		WTool { x: 14; y: 14; size: 28; glyph: 11; icon: "x"; onClicked: win.settingsOpen = false }
		Row {
			id: tabsRow
			anchors.horizontalCenter: parent.horizontalCenter; y: 12; spacing: 4
			Repeater {
				model: [["general", "General", "general"], ["tabs", "Tabs", "tabs"], ["profiles", "Profiles", "users"], ["passwords", "Passwords", "key"], ["search", "Search", "search"], ["privacy", "Privacy", "hand"],
					["websites", "Websites", "web"], ["extensions", "Extensions", "puzzle"], ["sync", "Sync", "sync"], ["advanced", "Advanced", "settings"]]
				Rectangle {
					id: tb
					required property var modelData
					readonly property bool lit: st.pane === modelData[0]
					width: 70; height: 54; radius: 14; color: lit ? Theme.fillStrong : tm.containsMouse ? Theme.fill : "transparent"
					Ico { anchors.horizontalCenter: parent.horizontalCenter; y: 8; name: tb.modelData[2]; size: 20; color: tb.lit ? Theme.accent : Theme.text2 }
					Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 } text: tb.modelData[1]; color: tb.lit ? Theme.accent : Theme.text2; font { family: Theme.font; pixelSize: 11; weight: tb.lit ? Font.Bold : Font.Medium } }
					MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { win.settingsPane = tb.modelData[0]; flick.contentY = 0 } }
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
					visible: st.pane === "profiles"; width: parent.width
					Caption { text: "Profiles" }
					Card {
						Repeater {
							model: st.store.everyProfile
							Row2 {
								id: prow
								required property var modelData
								label: modelData.id === st.store.pid ? "This window" : ""
								note: modelData.id === "" ? "The first profile. It cannot be removed." : ""
								Row {
									spacing: 8
									Typed { width: 170; value: prow.modelData.name; hint: "Name"; onDone: t => { if (t.trim() !== "" && t !== prow.modelData.name) st.store.editProfile(prow.modelData.id, "name", t.trim()) } }
									Row {
										anchors.verticalCenter: parent.verticalCenter; spacing: 4
										Repeater {
											model: st.store.profileColors
											Rectangle {
												required property string modelData
												width: 18; height: 18; radius: 9; color: modelData; anchors.verticalCenter: parent.verticalCenter
												border { width: prow.modelData.color === modelData ? 2 : 0; color: Theme.text }
												MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: st.store.editProfile(prow.modelData.id, "color", parent.modelData) }
											}
										}
									}
									Btn { label: "Open"; onClicked: { win.settingsOpen = false; win.wantWindow({ prof: prow.modelData.id }) } }
									Btn { visible: prow.modelData.id !== ""; label: "Delete"; danger: true; onClicked: { if (prow.modelData.id === st.store.pid) win.say("Close this profile's windows from another profile to delete it"); else st.store.removeProfile(prow.modelData.id) } }
								}
							}
						}
						Row2 {
							label: "New profile"
							Row { spacing: 8; Typed { id: newProf; width: 200; hint: "Work, School…"; onDone: t => {} } Btn { label: "Create"; onClicked: { if (newProf.text.trim() === "") return; st.store.addProfile(newProf.text); newProf.clear(); win.say("Profile created") } } }
						}
					}
					Text { width: parent.width; topPadding: 10; leftPadding: 14; rightPadding: 14; wrapMode: Text.Wrap; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
						text: "Each profile keeps its own favourites, bookmarks, history, Tab Groups, cookies and sign-ins, saved passwords and extensions. Settings are shared. Deleting a profile closes its windows and removes everything it kept." }
				}

				Column {
					visible: st.pane === "passwords"; width: parent.width
					Caption { text: "Passwords" }
					Card {
						Row2 { label: "Offer to save and fill in passwords"; note: "Passwords are kept encrypted in the WacOS keyring, never in a file of Web's. Never offered in Private Browsing."; Flip { key: "passwords" } }
						Row2 {
							label: "Keyring"
							note: st.store.root.keyringState === 1 ? "The system keyring is answering." : st.store.root.keyringState === -1 ? "The system keyring is not answering, so passwords cannot be saved or filled in right now." : "Checking…"
							Btn { label: "Check Again"; onClicked: st.store.checkKeyring(null) }
						}
					}
					Caption { text: st.store.logins.length === 0 ? "No saved passwords in this profile" : "Saved in “" + st.store.me.name + "”" }
					Card {
						visible: st.store.logins.length > 0
						Repeater {
							model: st.store.logins
							Row2 {
								id: lrow
								required property var modelData
								readonly property string key: modelData.h + " " + modelData.u
								label: modelData.h
								note: (modelData.u || "(no name)") + (st.shownPassword === key ? "   ·   " + st.shownValue : "")
								Row {
									spacing: 8
									Btn { label: st.shownPassword === lrow.key ? "Hide" : "Show"; onClicked: { if (st.shownPassword === lrow.key) { st.shownPassword = ""; st.shownValue = "" } else st.store.password(lrow.modelData.h, lrow.modelData.u, p => { st.shownPassword = lrow.key; st.shownValue = p === null ? "(the keyring did not answer)" : p }) } }
									Btn { label: "Copy"; onClicked: st.store.password(lrow.modelData.h, lrow.modelData.u, p => { if (p !== null) win.copy(p); else win.say("The keyring did not give the password") }) }
									Btn { label: "Remove"; danger: true; onClicked: st.store.removeLogin(lrow.modelData.h, lrow.modelData.u) }
								}
							}
						}
					}
					Caption { visible: st.store.neverSave.length > 0; text: "Never saved for" }
					Card {
						visible: st.store.neverSave.length > 0
						Repeater { model: st.store.neverSave; Row2 { required property string modelData; label: modelData; Btn { label: "Remove"; onClicked: st.store.setNever(parent.parent.modelData, false) } } }
					}
					Caption { text: "AutoFill contact info" }
					Card {
						Row2 { label: "Name"; Entry { key: "contactName"; hint: "First and last name" } }
						Row2 { label: "Email"; Entry { key: "contactEmail"; hint: "name@example.com" } }
						Row2 { label: "Phone"; Entry { key: "contactPhone" } }
						Row2 { label: "Street"; Entry { key: "contactStreet" } }
						Row2 { label: "City"; Entry { key: "contactCity" } }
						Row2 { label: "Postcode"; Entry { key: "contactPostcode" } }
						Row2 { label: "Country"; note: "Filled in from the key button in the address field, only when you choose it."; Entry { key: "contactCountry" } }
					}
				}

				Column {
					visible: st.pane === "extensions"; width: parent.width
					Caption { text: "Extensions in “" + st.store.me.name + "”" }
					Card {
						Repeater {
							model: st.visible ? st.store.extList : []
							Row2 {
								id: erow
								required property var modelData
								label: modelData.name
								note: modelData.error !== "" ? modelData.error : modelData.description
								Row { spacing: 8; Btn { label: "Remove"; danger: true; onClicked: st.store.removeExtension(erow.modelData.path) } WToggle { anchors.verticalCenter: parent.verticalCenter; on: erow.modelData.on; onToggled: v => st.store.enableExtension(erow.modelData.path, v) } }
							}
						}
						Row2 {
							label: "Add an extension"
							note: "Paste the address of its page in the Chrome Web Store, or the path of a .crx file, a .zip file or a folder. On a Chrome Web Store page the address field also shows “Add to Web”."
							Row { spacing: 8; Typed { id: extSrc; width: 230; hint: "chromewebstore.google.com/detail/…"; onDone: t => {} } Btn { label: st.store.extBusy !== "" ? "Adding…" : "Add"; onClicked: { st.store.addExtension(extSrc.text); extSrc.clear() } } }
						}
						Row2 { label: "Find extensions"; Btn { label: "Open Chrome Web Store"; onClicked: { win.settingsOpen = false; win.newTab("https://chromewebstore.google.com/category/extensions", {}) } } }
					}
					Text { width: parent.width; topPadding: 10; leftPadding: 14; rightPadding: 14; wrapMode: Text.Wrap; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
						text: "Web runs extensions made for Chrome, not Safari's own. The engine supports the common parts (scripts and styles added to pages, an extension's own panel and options, storage, messaging); extensions that need other parts of Chrome may not work fully. Extensions are off in Private Browsing." }
				}

				Column {
					visible: st.pane === "sync"; width: parent.width
					Caption { text: "Sync between your computers" }
					Card {
						Row2 { label: "Sync through"; Pick { key: "syncMode"; model: [["off", "Off"], ["folder", "A Folder"], ["dav", "WebDAV"]] } }
						Row2 { visible: st.store.opt("syncMode") === "folder"; label: "Folder"; note: "A folder that Syncthing, Nextcloud, Dropbox or a similar service already keeps the same on your computers."; Entry { key: "syncFolder"; hint: "~/Sync" } }
						Row2 { visible: st.store.opt("syncMode") === "dav"; label: "Server address"; Entry { key: "syncUrl"; hint: "https://cloud.example.com/remote.php/dav/files/me/Web" } }
						Row2 { visible: st.store.opt("syncMode") === "dav"; label: "Name"; Entry { key: "syncUser" } }
						Row2 { visible: st.store.opt("syncMode") === "dav"; label: "Password"; note: "Kept in the WacOS keyring."; Typed { secret: true; hint: "Type it, then press Return"; onDone: t => { if (t !== "") { st.store.sync.setDavPassword(t); win.say("Password kept in the keyring") } } } }
						Row2 { label: "This computer's name"; note: "Shown on your other computers above its open tabs."; Entry { key: "syncDevice"; hint: st.store.sync.deviceName } }
						Row2 {
							label: st.store.sync.busy ? "Syncing…" : st.store.sync.error !== "" ? "Sync did not work" : st.store.sync.last > 0 ? "Synced at " + Qt.formatTime(new Date(st.store.sync.last), "h:mm AP") : st.store.sync.on ? "Not synced yet" : "Sync is off"
							note: st.store.sync.error
							Btn { label: "Sync Now"; onClicked: { if (st.store.sync.on) st.store.sync.now(); else win.say("Choose a folder or a server first") } }
						}
					}
					Text { width: parent.width; topPadding: 10; leftPadding: 14; rightPadding: 14; wrapMode: Text.Wrap; color: Theme.text2; font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
						text: "Favourites, bookmarks, the Reading List and Tab Groups are kept the same on every computer that uses the same folder or server, and the sidebar lists the tabs open on the others. For each of these the copy changed last wins. Passwords and history stay on this computer. This is Web's own sync, not iCloud: it works between WacOS computers, not with Safari on a Mac or iPhone." }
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
					Caption { text: "Translation" }
					Card {
						Row2 { label: "Translate pages into"; note: "Page menu > Translate Page lists every language; this one comes first."; Pick { key: "trLang"; model: [["", "System"], ["en", "English"], ["hi", "Hindi"], ["mr", "Marathi"], ["es", "Spanish"], ["fr", "French"], ["de", "German"]] } }
						Row2 { label: "Translate with"; note: "The page's text is sent to the service you choose. Google Translate needs nothing set up. LibreTranslate is open source and can run on your own computer or server."; Pick { key: "trEngine"; model: [["google", "Google Translate"], ["libre", "LibreTranslate"]] } }
						Row2 { visible: st.store.opt("trEngine") === "libre"; label: "LibreTranslate server"; Entry { key: "trUrl"; hint: "https://translate.example.com" } }
						Row2 { visible: st.store.opt("trEngine") === "libre"; label: "API key"; note: ""; Entry { key: "trKey"; hint: "Only if the server asks for one" } }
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
