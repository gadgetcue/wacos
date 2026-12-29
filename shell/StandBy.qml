import "lib/Paths.js" as Paths
import "lib/Widgets.js" as W
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "lib/Sun.js" as Sun

// StandBy: full-screen clocks and glanceable pairs, chosen in Settings. Left and Right (or a click, or the wheel)
// change the screen; Up and Down change the clock face; N switches the red night look. All drawings are WacOS's own.
Item {
	id: sb
	property bool primary: true
	property bool still: false          // a small preview in Settings: nothing moves
	property string only: ""            // show just this screen (previews)
	signal leave()

	readonly property var pages: only !== "" ? [only] : Saver.chosen
	property int at: Math.max(0, pages.indexOf(Saver.firstScreen))
	readonly property string pageId: pages[Math.min(at, pages.length - 1)]
	property var faceAt: ({})           // a clock page's face after Up or Down
	readonly property string face: pageId.startsWith("face:") ? (faceAt[pageId] || pageId.slice(5)) : ""
	property bool nightToggle: false
	property date now: new Date()
	Timer { interval: 1000; repeat: true; running: !sb.still; onTriggered: sb.now = new Date() }
	readonly property bool night: { const h = now.getHours(); const auto = Saver.night === "on" || (Saver.night === "auto" && (h >= 22 || h < 6)); return auto !== nightToggle }
	readonly property bool anim: Theme.motion && Saver.sw("standby-animations") && !still
	property real hue: 0
	NumberAnimation on hue { running: Saver.colour === "rainbow" && !sb.still; loops: Animation.Infinite; from: 0; to: 1; duration: 60000 }
	readonly property color ink: night ? "#ff3b30" : Saver.colour === "rainbow" ? Qt.hsla(hue, 0.85, 0.66, 1) : (Saver.colours.find(c => c[0] === Saver.colour) || Saver.colours[0])[2]
	readonly property color soft: night ? Qt.rgba(1, 0.23, 0.19, 0.55) : Qt.rgba(1, 1, 1, 0.55)
	readonly property color plain: night ? "#ff3b30" : "#ffffff"
	readonly property real u: height / 100   // one hundredth of the height: every size is given in these
	readonly property bool h24: Prefs.opt("clock-24h", false) === true
	function hm(d) { return W.clock(d, h24) }
	// The hour alone. (Qt's "h" counts to 23 unless the same text also asks for AM or PM.)
	function hh(padded) { const h = h24 ? now.getHours() : now.getHours() % 12 || 12; return padded ? W.pad(h) : String(h) }

	function go(by) { at = (at + by + pages.length) % pages.length; dots.restart() }
	function nextFace(by) {
		if (face === "") return
		const names = Saver.faces.map(f => f[0])
		const f = Object.assign({}, faceAt); f[pageId] = names[(names.indexOf(face) + by + names.length) % names.length]; faceAt = f
	}
	// Returns true when the key was StandBy's own; any other key leaves.
	function key(k) {
		if (k === Qt.Key_Left) go(-1); else if (k === Qt.Key_Right) go(1)
		else if (k === Qt.Key_Up) nextFace(-1); else if (k === Qt.Key_Down) nextFace(1)
		else if (k === Qt.Key_N) nightToggle = !nightToggle
		else return false
		return true
	}
	function tap(x, y) { if (face !== "") nextFace(1); else go(1) }
	function wheel(delta, vertical) { if (vertical && face !== "") nextFace(delta < 0 ? 1 : -1); else go(delta < 0 ? 1 : -1) }

	Rectangle { anchors.fill: parent; color: "#000000" }

	// ---------- pieces ----------
	component Hand: Rectangle {
	property Item dial
		property real turn: 0
		property real len: 0.5
		property real thick: 0.03
		width: (dial ? dial.r : 0) * thick; height: (dial ? dial.r : 0) * len; radius: width / 2
		x: (dial ? dial.width : 0) / 2 - width / 2; y: (dial ? dial.height : 0) / 2 - height + width / 2
		transformOrigin: Item.Bottom
		transform: Rotation { origin.x: width / 2; origin.y: height - width / 2; angle: turn }
		antialiasing: true
	}

	component Dial: Item {
		id: dial
		readonly property Item dialRef: dial
		property string shape: "round"   // round, square, wide
		property bool numbers: true
		readonly property real r: Math.min(width, height) / 2
		readonly property real secs: sb.now.getSeconds() + (sb.anim && Saver.sw("standby-sweep") ? sweep.ms / 1000 : 0)
		Item { id: sweep; property real ms: 0; NumberAnimation on ms { running: sb.anim && Saver.sw("standby-sweep"); loops: Animation.Infinite; from: 0; to: 1000; duration: 1000 } Connections { target: sb; function onNowChanged() { sweep.ms = 0 } } }
		Rectangle { anchors.fill: parent; radius: dial.shape === "round" ? dial.r : dial.r * 0.36; color: sb.night ? "#140202" : "#16171c"; border { width: Math.max(1, sb.u * 0.25); color: Qt.rgba(1, 1, 1, sb.night ? 0.08 : 0.14) } }
		Repeater {
			model: 60
			Rectangle {
				required property int index
				readonly property bool big: index % 5 === 0
				readonly property real a: index * 6 * Math.PI / 180
				// on a square or wide dial the marks sit along the edge
				readonly property real reach: dial.shape === "round" ? dial.r * 0.9 : Math.min((dial.width / 2 - dial.r * 0.12) / Math.max(0.0001, Math.abs(Math.sin(a))), (dial.height / 2 - dial.r * 0.12) / Math.max(0.0001, Math.abs(Math.cos(a))))
				width: big ? dial.r * 0.022 : dial.r * 0.01; height: big ? dial.r * 0.09 : dial.r * 0.045; radius: width / 2
				color: big ? sb.plain : sb.soft
				visible: dial.shape !== "wide" || big
				x: dial.width / 2 + Math.sin(a) * reach - width / 2
				y: dial.height / 2 - Math.cos(a) * reach - height / 2
				rotation: index * 6
			}
		}
		Repeater {
			model: dial.numbers ? 12 : 0
			Text {
				required property int index
				readonly property real a: (index + 1) * 30 * Math.PI / 180
				readonly property real reach: dial.shape === "round" ? dial.r * 0.72 : Math.min((dial.width / 2 - dial.r * 0.32) / Math.max(0.0001, Math.abs(Math.sin(a))), (dial.height / 2 - dial.r * 0.32) / Math.max(0.0001, Math.abs(Math.cos(a))))
				text: index + 1
				color: sb.plain
				font { family: Theme.font; pixelSize: dial.r * 0.17; weight: Font.Bold }
				x: dial.width / 2 + Math.sin(a) * reach - width / 2
				y: dial.height / 2 - Math.cos(a) * reach - height / 2
			}
		}
		Hand { dial: dialRef; turn: (sb.now.getHours() % 12) * 30 + sb.now.getMinutes() * 0.5; len: 0.48; thick: 0.05; color: sb.plain }
		Hand { dial: dialRef; turn: sb.now.getMinutes() * 6 + sb.now.getSeconds() * 0.1; len: 0.74; thick: 0.036; color: sb.plain }
		Hand { dial: dialRef; turn: dial.secs * 6; len: 0.82; thick: 0.014; color: sb.night ? "#ff3b30" : (Saver.colour === "white" ? "#ff9f0a" : sb.ink) }
		Rectangle { anchors.centerIn: parent; width: dial.r * 0.07; height: width; radius: width / 2; color: sb.night ? "#ff3b30" : (Saver.colour === "white" ? "#ff9f0a" : sb.ink) }
	}

	// The month, today marked.
	component Month: Item {
		id: month
		readonly property date d: sb.now
		readonly property int first: new Date(d.getFullYear(), d.getMonth(), 1).getDay()
		readonly property int days: new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
		readonly property real cell: Math.min(width / 7, height / 8)
		Text { id: mname; text: Qt.formatDate(month.d, "MMMM").toUpperCase(); color: sb.night ? "#ff3b30" : "#ff453a"; font { family: Theme.font; pixelSize: month.cell * 0.5; weight: Font.ExtraBold; letterSpacing: 1 } }
		Grid {
			y: month.cell
			columns: 7
			Repeater { model: ["S", "M", "T", "W", "T", "F", "S"]; Text { required property string modelData; width: month.cell; height: month.cell * 0.8; text: modelData; color: sb.soft; horizontalAlignment: Text.AlignHCenter; font { family: Theme.font; pixelSize: month.cell * 0.36; weight: Font.Bold } } }
			Repeater {
				model: month.first + month.days
				Item {
					required property int index
					readonly property int day: index - month.first + 1
					readonly property bool today: day === month.d.getDate()
					width: month.cell; height: month.cell
					Rectangle { anchors.centerIn: parent; visible: parent.today; width: month.cell * 0.86; height: width; radius: width / 2; color: sb.night ? "#ff3b30" : "#ff453a" }
					Text { anchors.centerIn: parent; visible: parent.day > 0; text: parent.day; color: parent.today ? (sb.night ? "#000000" : "#ffffff") : sb.plain; font { family: Theme.font; pixelSize: month.cell * 0.46; weight: Font.Bold } }
				}
			}
		}
	}

	// A card for the pairs.
	component Card: Rectangle { radius: sb.u * 7; color: sb.night ? "#120202" : "#17181d" }

	// Weather from the Weather app's saved answer; nothing is asked from here.
	property var weather: null
	FileView {
		path: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/wacos/weather.json"
		printErrors: false
		onLoaded: { try { sb.weather = JSON.parse(text()) } catch (e) { sb.weather = null } }
	}
	component WeatherCard: Card {
		readonly property var cur: sb.weather && sb.weather.current ? sb.weather.current : null
		Column {
			anchors { fill: parent; margins: sb.u * 6 }
			spacing: sb.u * 1.5
			Text { text: sb.weather && sb.weather.place ? String(sb.weather.place.name || sb.weather.place) : "Weather"; color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 5; weight: Font.Bold } }
			Text { text: parent.parent.cur && parent.parent.cur.temperature_2m !== undefined ? Math.round(parent.parent.cur.temperature_2m) + "°" : "--"; color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 22; weight: Font.Light } }
			Text { width: parent.width; wrapMode: Text.Wrap; text: parent.parent.cur ? "Feels like " + Math.round(parent.parent.cur.apparent_temperature !== undefined ? parent.parent.cur.apparent_temperature : parent.parent.cur.temperature_2m) + "°" : "Open Weather once to fill this in."; color: sb.soft; font { family: Theme.font; weight: Font.Medium; pixelSize: sb.u * 4 } }
		}
	}
	component DateCard: Card {
		Column {
			anchors.centerIn: parent
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(sb.now, "dddd").toUpperCase(); color: sb.night ? "#ff3b30" : "#ff453a"; font { family: Theme.font; pixelSize: sb.u * 6; weight: Font.ExtraBold; letterSpacing: 2 } }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: sb.now.getDate(); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 40; weight: Font.Bold } }
		}
	}
	component DigitalCard: Card {
		Text { anchors.centerIn: parent; text: sb.hm(sb.now); color: sb.ink; fontSizeMode: Text.HorizontalFit; width: parent.width * 0.86; horizontalAlignment: Text.AlignHCenter; font { family: Theme.font; pixelSize: sb.u * 30; weight: Font.Bold; features: { "tnum": 1 } } }
	}

	// A digit that rolls up into the next one.
	component Roll: Item {
		id: roll
		property string digit: "0"
		property real size: 10
		property string shown: digit
		property string old: digit
		width: size * 0.62; height: size * 1.1
		clip: true
		onDigitChanged: { if (!sb.anim) { shown = digit; return } old = shown; shown = digit; slide.restart() }
		property real t: 1
		NumberAnimation { id: slide; target: roll; property: "t"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
		Text { y: -roll.t * roll.height; width: roll.width; horizontalAlignment: Text.AlignHCenter; text: roll.old; color: sb.ink; opacity: 1 - roll.t; font { family: Theme.font; pixelSize: roll.size; weight: Font.Bold } }
		Text { y: (1 - roll.t) * roll.height; width: roll.width; horizontalAlignment: Text.AlignHCenter; text: roll.shown; color: sb.ink; font { family: Theme.font; pixelSize: roll.size; weight: Font.Bold } }
	}

	// A coarse map of the land, one letter per 5 degrees ("#" is land). Drawn for WacOS.
	readonly property var land: [
		"........................................................................",
		"...........#######......####.......................#####................",
		"....######################.....####....######################.#######...",
		"..########################.....###...###################################",
		"....####################..............##################################",
		".....##################...........######################################",
		"........##############............#####################################.",
		".........############............#.####...###########################...",
		"..........##########.............##########.######################......",
		"...........#######...............###############.###############........",
		"............#####................################..#####..####..........",
		".............####................###############....###....##...........",
		"..............#####...............##############.....#.....###..........",
		"...............######................##########............####.........",
		"...............########...............########..............#...###.....",
		"................########..............#######...................####....",
		"................#######................#####.#...............#########..",
		".................######................####..#...............#########..",
		".................####...................###...................#######...",
		".................###....................##......................##......",
		".................##.................................................##..",
		"................##......................................................",
		"........................................................................",
		".........................####################################..........."]

	// ---------- the screens ----------
	Loader {
		id: screen
		anchors.fill: parent
		sourceComponent: {
			const p = sb.pageId
			if (p === "clock+calendar") return pairClockCal
			if (p === "round+calendar") return pairRoundCal
			if (p === "clock+weather") return pairClockWeather
			if (p === "date+calendar") return pairDateCal
			if (p === "date+weather") return pairDateWeather
			if (p === "music") return music
			if (p === "photos") return photos
			return ({ digital: fDigital, rolling: fRolling, analog: fAnalog, square: fSquare, wide: fWide, solar: fSolar, numeral: fNumeral, worldmap: fMap, world: fWorld, float: fFloat, bold: fBold, stacked: fStacked, minimal: fMinimal })[sb.face] || fDigital
		}
		// a page slides in from the side it was asked from
		onSourceComponentChanged: if (sb.anim) arrive.restart()
		NumberAnimation { id: arrive; target: screen; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
	}

	Component { id: fDigital; Item {
		Text { anchors.centerIn: parent; anchors.verticalCenterOffset: -sb.u * 4; text: sb.hm(sb.now); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 52; weight: Font.Bold; features: { "tnum": 1 } } }
		Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sb.u * 12 } text: Qt.formatDate(sb.now, "dddd, d MMMM"); color: sb.soft; font { family: Theme.font; pixelSize: sb.u * 6; weight: Font.DemiBold } }
	} }
	Component { id: fRolling; Item {
		readonly property string t: sb.hh(true) + Qt.formatTime(sb.now, "mmss")
		Row {
			anchors.centerIn: parent
			Repeater {
				model: 8
				Item {
					required property int index
					readonly property bool colon: index === 2 || index === 5
					width: colon ? sb.u * 10 : sb.u * 22; height: sb.u * 40
					Text { visible: parent.colon; anchors.centerIn: parent; text: ":"; color: sb.soft; font { family: Theme.font; pixelSize: sb.u * 30; weight: Font.Bold } }
					Roll { visible: !parent.colon; anchors.centerIn: parent; size: sb.u * 34; digit: parent.colon ? "0" : parent.parent.parent.t[parent.index - (parent.index > 5 ? 2 : parent.index > 2 ? 1 : 0)] }
				}
			}
		}
	} }
	Component { id: fAnalog; Item { Dial { anchors.centerIn: parent; width: sb.u * 86; height: width } } }
	Component { id: fSquare; Item { Dial { anchors.centerIn: parent; width: sb.u * 84; height: width; shape: "square" } } }
	Component { id: fWide; Item { Dial { anchors.centerIn: parent; width: Math.min(parent.width * 0.9, sb.u * 170); height: sb.u * 84; shape: "wide"; numbers: false } } }
	Component { id: fSolar; Item {
		id: solar
		readonly property var t: Sun.times(sb.now, Sun.place(Walls.city))
		readonly property real part: { const a = t.rise.getTime(), b = t.set.getTime(), n = sb.now.getTime(); return (n - a) / (b - a) }   // 0 sunrise .. 1 sunset
		Canvas {
			id: arc
			anchors.fill: parent
			readonly property real part: solar.part
			readonly property color c1: sb.ink
			onPartChanged: requestPaint(); onC1Changed: requestPaint()
			onPaint: {
				const c = getContext("2d"), w = width, h = height, cx = w / 2, base = h * 0.66, rx = w * 0.36, ry = h * 0.42
				c.reset()
				c.lineWidth = Math.max(1.5, h * 0.006)
				c.strokeStyle = sb.night ? "rgba(255,59,48,0.35)" : "rgba(255,255,255,0.3)"
				c.beginPath(); c.moveTo(w * 0.06, base); c.lineTo(w * 0.94, base); c.stroke()
				c.beginPath()
				for (let i = 0; i <= 60; i++) { const a = Math.PI * (1 - i / 60); const x = cx + Math.cos(a) * rx, y = base - Math.sin(a) * ry; if (i === 0) c.moveTo(x, y); else c.lineTo(x, y) }
				c.stroke()
				const p = Math.max(-0.12, Math.min(1.12, part)), a = Math.PI * (1 - p)
				const sx = cx + Math.cos(a) * rx, sy = base - Math.sin(a) * ry * (p < 0 || p > 1 ? -0.5 : 1)
				c.fillStyle = c1
				c.beginPath(); c.arc(sx, sy, h * 0.035, 0, 2 * Math.PI); c.fill()
			}
		}
		Text { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: sb.u * 34 } text: sb.hm(sb.now); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 22; weight: Font.Bold } }
		Text { anchors { left: parent.left; leftMargin: parent.width * 0.1; bottom: parent.bottom; bottomMargin: sb.u * 14 } text: "Sunrise " + sb.hm(solar.t.rise); color: sb.soft; font { family: Theme.font; weight: Font.Medium; pixelSize: sb.u * 5 } }
		Text { anchors { right: parent.right; rightMargin: parent.width * 0.1; bottom: parent.bottom; bottomMargin: sb.u * 14 } text: "Sunset " + sb.hm(solar.t.set); color: sb.soft; font { family: Theme.font; weight: Font.Medium; pixelSize: sb.u * 5 } }
	} }
	Component { id: fNumeral; Item {
		Text { anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: parent.width * 0.08 } text: sb.hh(sb.h24); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 78; weight: Font.ExtraBold } }
		Column {
			anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: parent.width * 0.1 }
			Text { anchors.right: parent.right; text: Qt.formatTime(sb.now, "mm"); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 34; weight: Font.Bold } }
			Text { anchors.right: parent.right; text: Qt.formatDate(sb.now, "ddd d MMM"); color: sb.soft; font { family: Theme.font; pixelSize: sb.u * 7; weight: Font.DemiBold } }
		}
	} }
	Component { id: fMap; Item {
		Canvas {
			id: map
			anchors { fill: parent; margins: sb.u * 8; bottomMargin: sb.u * 22 }
			readonly property int minute: sb.now.getHours() * 60 + sb.now.getMinutes()
			readonly property bool red: sb.night
			onMinuteChanged: requestPaint(); onRedChanged: requestPaint()
			onPaint: {
				const c = getContext("2d"), rows = sb.land.length, cols = 72, cw = width / cols, ch = height / rows, r = Math.min(cw, ch) * 0.32
				c.reset()
				// where the sun is overhead now
				const utc = sb.now.getUTCHours() + sb.now.getUTCMinutes() / 60
				const sunLon = (12 - utc) * 15, day = Sun.dayOfYear(sb.now)
				const dec = -23.44 * Math.cos(2 * Math.PI * (day + 10) / 365) * Math.PI / 180
				for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
					if (sb.land[y][x] !== "#") continue
					const lon = (-180 + (x + 0.5) * 5) * Math.PI / 180, lat = (85 - y * 7) * Math.PI / 180
					const lit = Math.sin(lat) * Math.sin(dec) + Math.cos(lat) * Math.cos(dec) * Math.cos(lon - sunLon * Math.PI / 180) > 0
					c.fillStyle = red ? (lit ? "rgba(255,59,48,0.95)" : "rgba(255,59,48,0.3)") : (lit ? "rgba(255,255,255,0.92)" : "rgba(255,255,255,0.25)")
					c.beginPath(); c.arc((x + 0.5) * cw, (y + 0.5) * ch, r, 0, 2 * Math.PI); c.fill()
				}
			}
		}
		Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sb.u * 5 } text: sb.hm(sb.now); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 14; weight: Font.Bold } }
	} }
	Component { id: fWorld; Item {
		readonly property var places: [["Local", null], ["London", 0], ["New York", -5], ["Tokyo", 9], ["Sydney", 10], ["Dubai", 4]]
		Grid {
			anchors.centerIn: parent
			columns: 3; columnSpacing: sb.u * 14; rowSpacing: sb.u * 10
			Repeater {
				model: parent.parent.places
				Column {
					required property var modelData
					readonly property date t: modelData[1] === null ? sb.now : new Date(sb.now.getTime() + (sb.now.getTimezoneOffset() + modelData[1] * 60) * 60000)
					Text { text: modelData[0]; color: sb.soft; font { family: Theme.font; pixelSize: sb.u * 5; weight: Font.DemiBold } }
					Text { text: sb.hm(parent.t); color: modelData[1] === null ? sb.ink : sb.plain; font { family: Theme.font; pixelSize: sb.u * 17; weight: Font.Bold } }
				}
			}
		}
		Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sb.u * 5 } text: "Standard time, without summer time"; color: sb.soft; font { family: Theme.font; weight: Font.Medium; pixelSize: sb.u * 3 } }
	} }
	Component { id: fFloat; Item {
		Text {
			id: h; text: sb.hh(sb.h24); color: sb.ink
			x: parent.width * 0.22; y: parent.height * 0.06
			font { family: Theme.font; pixelSize: sb.u * 56; weight: Font.Black }
			SequentialAnimation on y { running: sb.anim; loops: Animation.Infinite; NumberAnimation { to: sb.height * 0.1; duration: 5000; easing.type: Easing.InOutSine } NumberAnimation { to: sb.height * 0.04; duration: 5000; easing.type: Easing.InOutSine } }
		}
		Text {
			text: Qt.formatTime(sb.now, "mm"); color: sb.plain; opacity: 0.9
			x: parent.width * 0.5; y: parent.height * 0.36
			font { family: Theme.font; pixelSize: sb.u * 56; weight: Font.Black }
			SequentialAnimation on y { running: sb.anim; loops: Animation.Infinite; NumberAnimation { to: sb.height * 0.32; duration: 6000; easing.type: Easing.InOutSine } NumberAnimation { to: sb.height * 0.38; duration: 6000; easing.type: Easing.InOutSine } }
		}
	} }
	Component { id: fBold; Item {
		Text { anchors.centerIn: parent; text: sb.hm(sb.now).replace(":", ""); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 70; weight: Font.Black; letterSpacing: -sb.u * 2 } }
	} }
	Component { id: fStacked; Item {
		Column {
			anchors.centerIn: parent
			spacing: -sb.u * 9
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: sb.hh(true); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 52; weight: Font.ExtraBold } }
			Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(sb.now, "mm"); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 52; weight: Font.ExtraBold } }
		}
	} }
	Component { id: fMinimal; Item {
		Text { anchors.centerIn: parent; text: sb.hm(sb.now); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 26; weight: Font.Light; letterSpacing: sb.u * 1.5 } }
	} }

	component Pair: Item {
		default property alias cards: row.data
		RowLayout { id: row; anchors { fill: parent; margins: sb.u * 9 } spacing: sb.u * 7 }
	}
	Component { id: pairClockCal; Pair { DigitalCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } Card { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Month { anchors { fill: parent; margins: sb.u * 7 } } } } }
	Component { id: pairRoundCal; Pair { Item { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Dial { anchors.centerIn: parent; width: Math.min(parent.width, parent.height); height: width } } Card { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Month { anchors { fill: parent; margins: sb.u * 7 } } } } }
	Component { id: pairClockWeather; Pair { DigitalCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } WeatherCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } } }
	Component { id: pairDateCal; Pair { DateCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } Card { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1; Month { anchors { fill: parent; margins: sb.u * 7 } } } } }
	Component { id: pairDateWeather; Pair { DateCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } WeatherCard { Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1 } } }

	Component { id: music; Item {
		readonly property var player: { const l = Mpris.players.values; return l.find(p => p.isPlaying) || l[0] || null }
		Row {
			anchors.centerIn: parent
			spacing: sb.u * 8
			Rectangle {
				width: sb.u * 56; height: width; radius: sb.u * 5; clip: true
				color: sb.night ? "#140202" : "#1c1d22"
				Image { anchors.fill: parent; source: parent.parent.parent.player ? parent.parent.parent.player.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; visible: !sb.night; asynchronous: true }
				Ico { anchors.centerIn: parent; visible: parent.children[0].status !== Image.Ready || sb.night; name: "music"; size: sb.u * 20; color: sb.soft }
			}
			Column {
				anchors.verticalCenter: parent.verticalCenter
				width: sb.u * 70; spacing: sb.u * 2
				Text { width: parent.width; elide: Text.ElideRight; text: parent.parent.parent.player ? (parent.parent.parent.player.trackTitle || "Not Playing") : "Not Playing"; color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 8; weight: Font.Bold } }
				Text { width: parent.width; elide: Text.ElideRight; text: parent.parent.parent.player ? (parent.parent.parent.player.trackArtist || "") : ""; color: sb.soft; font { family: Theme.font; weight: Font.Medium; pixelSize: sb.u * 5.5 } }
				Text { text: sb.hm(sb.now); color: sb.ink; font { family: Theme.font; pixelSize: sb.u * 14; weight: Font.Bold } }
			}
		}
	} }

	Component { id: photos; Item {
		id: ph
		property var files: []
		property int n: 0
		Process {
			running: Saver.photoFolder !== "" && !sb.still
			command: ["wacos-wallpaper", "folder", Saver.photoFolder]
			stdout: StdioCollector { onStreamFinished: ph.files = text.split("\n").filter(f => /\.(jpe?g|png|bmp|webp)$/i.test(f)) }
		}
		Timer { interval: 12000; repeat: true; running: ph.files.length > 1; onTriggered: ph.n = (ph.n + 1) % ph.files.length }
		Image {
			id: shot
			anchors.fill: parent
			source: ph.files.length > 0 ? Paths.url(ph.files[ph.n]) : (Walls.still !== "" ? Walls.still : Walls.fallback)
			fillMode: Image.PreserveAspectCrop
			sourceSize.width: sb.width; sourceSize.height: sb.height
			asynchronous: true
		}
		Rectangle { anchors.fill: parent; visible: sb.night; color: "#b00000"; opacity: 0.55 }   // the red night look over the picture
		Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: parent.height * 0.45; gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.7) } } }
		Column {
			anchors { left: parent.left; bottom: parent.bottom; margins: sb.u * 8 }
			Text { text: sb.hm(sb.now); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 22; weight: Font.Bold } }
			Text {
				visible: Saver.sw("standby-captions")
				text: Qt.formatDate(sb.now, "dddd, d MMMM") + (ph.files.length > 0 ? "  ·  " + Saver.photoFolder.split("/").pop() : "")
				color: sb.soft; font { family: Theme.font; pixelSize: sb.u * 4.5; weight: Font.DemiBold }
			}
		}
	} }

	// ---------- overlays ----------
	// Battery ring, with a bolt of colour while charging.
	Item {
		visible: !sb.still && UPower.displayDevice && UPower.displayDevice.isLaptopBattery && (Saver.sw("standby-battery") || (Saver.sw("standby-charging") && !UPower.onBattery))
		anchors { right: parent.right; top: parent.top; margins: sb.u * 5 }
		width: sb.u * 9; height: width
		Canvas {
			anchors.fill: parent
			readonly property real level: UPower.displayDevice ? UPower.displayDevice.percentage : 0
			readonly property bool plugged: !UPower.onBattery
			onLevelChanged: requestPaint(); onPluggedChanged: requestPaint()
			onPaint: {
				const c = getContext("2d"), r = width / 2
				c.reset(); c.lineWidth = r * 0.22; c.lineCap = "round"
				c.strokeStyle = "rgba(255,255,255,0.18)"; c.beginPath(); c.arc(r, r, r * 0.8, 0, 2 * Math.PI); c.stroke()
				c.strokeStyle = sb.night ? "#ff3b30" : (plugged ? "#30d158" : "#ffffff")
				c.beginPath(); c.arc(r, r, r * 0.8, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0.02, level)); c.stroke()
			}
		}
		Text { anchors.centerIn: parent; text: Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100); color: sb.plain; font { family: Theme.font; pixelSize: sb.u * 3; weight: Font.Bold } }
	}
	// Page dots, shown for a moment after a change.
	Row {
		id: dotRow
		anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: sb.u * 2.5 }
		spacing: sb.u * 1.4
		visible: sb.pages.length > 1 && !sb.still
		opacity: dots.running ? 1 : 0
		Behavior on opacity { NumberAnimation { duration: Theme.normal } }
		Timer { id: dots; interval: 2200 }
		Repeater { model: sb.pages.length; Rectangle { required property int index; width: sb.u * 1.3; height: width; radius: width / 2; color: index === sb.at ? sb.plain : sb.soft; opacity: index === sb.at ? 1 : 0.5 } }
	}
}
