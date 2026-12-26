//@ pragma UseQApplication
//@ pragma AppId org.wacos.ActivityMonitor
import Quickshell
import Quickshell.Io
import QtQuick

// Activity Monitor: what is running, by processor or memory use, with a way to quit it.
ShellRoot {
	AppWindow {
		id: win
		head: 30
		title: "Activity Monitor"
		implicitWidth: 640
		implicitHeight: 460
		minimumSize: Qt.size(520, 320)

		property string tab: "CPU"
		property string query: ""
		property var rows: []
		property real selected: -1
		property var load: [] // recent total processor use, newest last
		property real memUsed: 0
		property real memTotal: 0
		readonly property var shown: rows.filter(r => query === "" || r.name.toLowerCase().indexOf(query.toLowerCase()) >= 0)
		readonly property real cores: Math.max(1, coreCount)
		property int coreCount: 1

		Process {
			id: ps
			command: ["sh", "-c", "nproc; awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{print t, t-a}' /proc/meminfo; ps -eo pid=,pcpu=,rss=,nlwp=,comm= --sort=-" + (win.tab === "Memory" ? "rss" : "pcpu")]
			stdout: StdioCollector {
				onStreamFinished: {
					const lines = text.split("\n")
					win.coreCount = parseInt(lines[0]) || 1
					const m = (lines[1] || "").split(" ")
					win.memTotal = (parseFloat(m[0]) || 0) / 1048576; win.memUsed = (parseFloat(m[1]) || 0) / 1048576
					const out = []
					let total = 0
					for (let i = 2; i < lines.length; i++) {
						const p = lines[i].trim().split(/\s+/)
						if (p.length < 5) continue
						const cpu = parseFloat(p[1]) || 0
						total += cpu
						out.push({ pid: parseInt(p[0]), cpu: cpu, mem: (parseFloat(p[2]) || 0) / 1024, threads: parseInt(p[3]) || 1, name: p.slice(4).join(" ") })
					}
					win.rows = out
					const l = win.load.slice(-59); l.push(Math.min(100, total / win.cores)); win.load = l
					graph.requestPaint()
				}
			}
		}
		Timer { interval: 2500; running: true; repeat: true; triggeredOnStart: true; onTriggered: ps.running = true }
		onTabChanged: ps.running = true

		// Toolbar
		Item {
			id: bar
			anchors { left: parent.left; right: parent.right; top: parent.top }
			height: 48
			Rectangle {
				x: 12; anchors.verticalCenter: parent.verticalCenter; width: 30; height: 28; radius: 14
				color: qm.containsMouse ? Theme.fill : "transparent"; opacity: win.selected >= 0 ? 1 : 0.35
				Ico { anchors.centerIn: parent; name: "x"; size: 14; color: Theme.text }
				MouseArea { id: qm; anchors.fill: parent; hoverEnabled: true; onClicked: if (win.selected >= 0) { Quickshell.execDetached(["kill", String(win.selected)]); win.selected = -1; ps.running = true } }
			}
			Row {
				anchors.centerIn: parent
				Repeater {
					model: ["CPU", "Memory"]
					Rectangle {
						required property string modelData
						width: tt.implicitWidth + 24; height: 24; radius: 12
						color: win.tab === modelData ? Theme.fillStrong : "transparent"
						Text { id: tt; anchors.centerIn: parent; text: parent.modelData; color: Theme.text; font { family: Theme.font; pixelSize: 12; weight: Font.Medium } }
						MouseArea { anchors.fill: parent; onClicked: win.tab = parent.modelData }
					}
				}
			}
			Rectangle {
				anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
				width: 150; height: 26; radius: 13; color: Theme.fill
				Ico { x: 8; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 13; color: Theme.text2 }
				TextInput { anchors { fill: parent; leftMargin: 28; rightMargin: 8 } verticalAlignment: TextInput.AlignVCenter; clip: true; color: Theme.text; font { family: Theme.font; pixelSize: 12 } onTextChanged: win.query = text }
			}
		}

		// Column headings
		Item {
			id: heads
			anchors { left: parent.left; right: parent.right; top: bar.bottom; leftMargin: 16; rightMargin: 16 }
			height: 22
			Text { text: "Process Name"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
			Text { anchors.right: parent.right; anchors.rightMargin: 150; text: win.tab === "Memory" ? "Memory" : "% CPU"; color: Theme.text; font { family: Theme.font; pixelSize: 11; weight: Font.Bold } }
			Text { anchors.right: parent.right; anchors.rightMargin: 70; text: "Threads"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
			Text { anchors.right: parent.right; text: "PID"; color: Theme.text2; font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold } }
		}
		ListView {
			anchors { left: parent.left; right: parent.right; top: heads.bottom; bottom: foot.top; leftMargin: 8; rightMargin: 8 }
			clip: true
			model: win.shown
			delegate: Rectangle {
				id: pr
				required property var modelData
				required property int index
				width: ListView.view.width; height: 22; radius: 6
				color: win.selected === modelData.pid ? Theme.accent : (index % 2 ? "transparent" : Qt.rgba(1, 1, 1, Theme.dark ? 0.03 : 0.0))
				Text { x: 8; width: parent.width - 260; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; text: pr.modelData.name; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
				Text { anchors { right: parent.right; rightMargin: 158; verticalCenter: parent.verticalCenter } text: win.tab === "Memory" ? (pr.modelData.mem >= 1024 ? (pr.modelData.mem / 1024).toFixed(2) + " GB" : pr.modelData.mem.toFixed(1) + " MB") : pr.modelData.cpu.toFixed(1); color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
				Text { anchors { right: parent.right; rightMargin: 78; verticalCenter: parent.verticalCenter } text: pr.modelData.threads; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
				Text { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: pr.modelData.pid; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
				MouseArea { anchors.fill: parent; onClicked: win.selected = pr.modelData.pid }
			}
		}

		// Summary
		Item {
			id: foot
			anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
			height: 70
			Grid {
				columns: 2; columnSpacing: 26; rowSpacing: 3
				Repeater {
					model: win.tab === "Memory"
						? ["Memory Used", win.memUsed.toFixed(1) + " GB", "Installed", win.memTotal.toFixed(1) + " GB", "Processes", String(win.rows.length)]
						: ["CPU Load", (win.load.length ? win.load[win.load.length - 1] : 0).toFixed(1) + "%", "Processes", String(win.rows.length), "Threads", String(win.rows.reduce((a, r) => a + r.threads, 0))]
					Text { required property string modelData; required property int index; text: modelData; color: index % 2 ? Theme.text : Theme.text2; font { family: Theme.font; pixelSize: 12; weight: index % 2 ? Font.DemiBold : Font.Normal } }
				}
			}
			Rectangle {
				anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
				width: parent.width - 230; radius: 8; color: win.card
				Canvas {
					id: graph
					anchors { fill: parent; margins: 4 }
					onPaint: {
						const ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
						const d = win.load; if (d.length < 2) return
						ctx.strokeStyle = "#32d74b"; ctx.lineWidth = 1.5; ctx.beginPath()
						for (let i = 0; i < d.length; i++) {
							const x = width - (d.length - 1 - i) * (width / 59), y = height - d[i] / 100 * height
							if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
						}
						ctx.stroke()
					}
				}
			}
		}
	}
}
