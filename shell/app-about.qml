//@ pragma UseQApplication
//@ pragma AppId org.wacos.About
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Shapes

// About This Computer, from the logo menu, laid out as in MacDock (and macOS): the computer, its
// model, a short two-column list of facts and "More Info…". Only the close button is live.
ShellRoot {
	AppWindow {
		id: win
		title: "About This Computer"
		implicitWidth: 280
		implicitHeight: 474
		minimumSize: Qt.size(280, 474)
		maximumSize: Qt.size(280, 474)
		canMinimise: false
		canZoom: false

		property var facts: ({})
		readonly property bool laptop: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery

		// Firmware often leaves these fields as placeholders.
		function real(s) {
			const l = (s || "").trim().toLowerCase()
			return l !== "" && !/system product|to be filled|default string|system manufacturer|system version|not specified|^o\.e\.m\.$|^none$/.test(l)
		}
		// Lenovo puts a type code in the product name and the sold name in the version.
		readonly property string model: {
			const by = facts.maker || "", sold = facts.version || ""
			if (by.toLowerCase().indexOf("lenovo") >= 0 && sold.length > 5 && real(sold)) return sold
			return real(facts.product) ? facts.product : "PC"
		}
		readonly property string maker: real(facts.maker) ? facts.maker : ""
		readonly property string processor: (facts.cpu || "").replace(/\((R|TM)\)/g, "").replace(/ (CPU|Processor)\b/g, "")
			.replace(/ @ .*$/, "").replace(/\s+(w\/|with) .*$/, "").replace(/\s+\d+-Core$/, "").trim()
		readonly property string graphics: {
			// One lspci name per card: "NVIDIA Corporation TU117M [GeForce GTX 1650] (rev a1)".
			const cards = (facts.gpu || "").split("|").filter(c => c.trim() !== "").map(c => {
				const s = c.replace(/\(rev [^)]*\)/, "").trim(), inside = s.match(/\[([^\]\/]+)[^\]]*\](?!.*\[)/)
				const by = /nvidia/i.test(s) ? "NVIDIA " : /advanced micro|\bamd\b/i.test(s) ? "AMD " : /intel/i.test(s) ? "Intel " : ""
				const name = inside ? inside[1] : s.replace(/ (Corporation|Inc\.)/g, "").replace(/^Intel /, "")
				return name.toLowerCase().indexOf(by.trim().toLowerCase()) === 0 ? name : by + name
			})
			const real = cards.filter(c => !/virtual|vmware|virtio|qxl/i.test(c))
			const list = real.length ? real : cards
			return list.find(c => /RTX|GTX| RX /.test(c)) || list[0] || ""
		}
		readonly property var rows: [
			["Processor", processor], ["Graphics", graphics],
			["Memory", facts.memkb ? Math.ceil(Number(facts.memkb) / 1048576) + " GB" : ""],
			["Name", facts.host || ""],
			["WacOS", (facts.os || "").replace(/^WacOS /, "") + (facts.level ? ", update " + facts.level : "")]
		].filter(r => r[1] !== "")

		Process {
			running: true
			command: ["sh", "-c", "d=/sys/class/dmi/id; . /etc/os-release; echo \"os=$PRETTY_NAME\"; " +
				"echo \"maker=$(cat $d/sys_vendor 2>/dev/null)\"; echo \"product=$(cat $d/product_name 2>/dev/null)\"; echo \"version=$(cat $d/product_version 2>/dev/null)\"; " +
				"echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)\"; echo \"memkb=$(awk '/MemTotal/ {print $2}' /proc/meminfo)\"; " +
				"echo \"gpu=$(lspci 2>/dev/null | grep -E 'VGA|3D|Display' | cut -d: -f3- | tr '\\n' '|')\"; " +
				"echo \"host=$(cat /etc/hostname 2>/dev/null)\"; echo \"level=$(cat /usr/share/wacos/update-level 2>/dev/null)\""]
			stdout: StdioCollector {
				onStreamFinished: {
					const f = {}
					for (const line of text.split("\n")) {
						const i = line.indexOf("=")
						if (i > 0) f[line.slice(0, i)] = line.slice(i + 1).trim()
					}
					win.facts = f
				}
			}
		}
		Shortcut { sequences: ["Escape", "Ctrl+W", "Ctrl+Q"]; onActivated: win.closeNow() }

		// Any empty spot drags the window.
		MouseArea { anchors.fill: parent; onPressed: win.startSystemMove() }

		// A laptop with its lid open, or a monitor on its stand.
		Item {
			x: 67; y: 90; width: 146; height: 100
			Rectangle {
				id: lid
				x: win.laptop ? 14 : 10; y: win.laptop ? 6 : 0
				width: parent.width - 2 * x; height: win.laptop ? 76 : 78
				radius: 6; color: "#18181b"; border { width: 1.2; color: "#96969c" }
				Shape {
					x: 4; y: 4; width: parent.width - 8; height: parent.height - 8
					preferredRendererType: Shape.CurveRenderer
					ShapePath {
						strokeWidth: -1
						fillGradient: LinearGradient {
							x1: 0; y1: 0; x2: lid.width - 8; y2: lid.height - 8
							GradientStop { position: 0; color: "#4682f5" }
							GradientStop { position: 1; color: "#b95ad7" }
						}
						PathRectangle { width: lid.width - 8; height: lid.height - 8; radius: 3 }
					}
				}
			}
			Rectangle { // the laptop's deck
				visible: win.laptop
				y: lid.y + lid.height + 1; width: parent.width; height: 8; radius: 3.5
				gradient: Gradient { GradientStop { position: 0; color: "#d6d6db" } GradientStop { position: 1; color: "#808086" } }
			}
			Shape { // the monitor's neck
				visible: !win.laptop
				preferredRendererType: Shape.CurveRenderer
				ShapePath {
					strokeWidth: -1; fillColor: "#a8a8ae"
					startX: 62; startY: 78
					PathLine { x: 84; y: 78 }
					PathLine { x: 89; y: 95 }
					PathLine { x: 57; y: 95 }
					PathLine { x: 62; y: 78 }
				}
			}
			Rectangle { visible: !win.laptop; x: 42; y: 94; width: 62; height: 5; radius: 2.5; color: "#c4c4ca" }
		}

		Text {
			x: 14; y: 224; width: 252; height: 32
			horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
			text: win.model; color: Theme.text
			fontSizeMode: Text.HorizontalFit; minimumPixelSize: 13; elide: Text.ElideRight
			font { family: Theme.font; pixelSize: 21; weight: Font.Bold }
		}
		Text {
			x: 14; y: 254; width: 252; height: 16
			horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
			text: win.maker; color: Theme.text2; elide: Text.ElideRight
			font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
		}
		Repeater {
			model: win.rows
			Item {
				id: row
				required property var modelData
				required property int index
				y: 288 + index * 16; width: 280; height: 16
				Text {
					width: 88; horizontalAlignment: Text.AlignRight
					text: row.modelData[0]; color: Theme.text
					font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
				}
				Text {
					x: 98; width: 174; elide: Text.ElideRight
					text: row.modelData[1]; color: Theme.text2
					font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
				}
			}
		}

		Rectangle {
			anchors.horizontalCenter: parent.horizontalCenter
			y: 380; width: moreText.implicitWidth + 24; height: 22; radius: 11
			color: Theme.dark ? Qt.rgba(1, 1, 1, moreArea.pressed ? 0.36 : moreArea.containsMouse ? 0.29 : 0.23)
				: Qt.rgba(0, 0, 0, moreArea.pressed ? 0.16 : moreArea.containsMouse ? 0.12 : 0.085)
			Text { id: moreText; anchors.centerIn: parent; text: "More Info…"; color: Theme.text; font { family: Theme.font; weight: Font.Medium; pixelSize: 13 } }
			MouseArea {
				id: moreArea; anchors.fill: parent; hoverEnabled: true
				onClicked: { Quickshell.execDetached(["wacos-settings", "about"]); win.closeNow() }
			}
		}
		Text {
			y: 436; width: 280; horizontalAlignment: Text.AlignHCenter
			text: "WacOS"; color: Theme.text2
			font { family: Theme.font; weight: Font.Medium; pixelSize: 11 }
		}
	}
}
