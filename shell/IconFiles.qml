pragma Singleton
import "lib/Paths.js" as Paths
import Quickshell
import Quickshell.Io
import QtQuick

// The person's own icon pictures. A PNG in ~/.local/share/wacos/icons named after the app
// ("Calculator.png", "System Settings.png") replaces WacOS's drawing of that app's icon.
Singleton {
	id: root
	readonly property string dir: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/wacos/icons"
	// drawing name -> file names it answers to, the first found wins
	readonly property var names: ({
		"apps": ["Apps"], "files": ["Finder", "Files"], "web": ["Safari", "Web"], "settings": ["System Settings", "Settings"],
		"store": ["App Store"], "calc": ["Calculator"], "cal": ["Calendar"], "remind": ["Reminders"], "clock": ["Clock"],
		"music": ["Music"], "phone": ["Phone"], "photos": ["Photos"], "preview": ["Preview"], "stickies": ["Stickies"],
		"term": ["Terminal"], "terminal": ["Terminal"], "textedit": ["TextEdit"], "pen": ["TextEdit"], "voicememos": ["Voice Memos"],
		"weather": ["Weather"], "activity": ["Activity Monitor"], "games": ["Games", "Chess"], "notes": ["Notes"],
		"trash": ["Trash"], "down": ["Downloads"]
	})
	property var have: ({})
	function find(name) {
		const list = names[name] || (name ? [name] : [])
		for (let i = 0; i < list.length; i++) if (have[list[i]]) return Paths.url(dir + "/" + list[i] + ".png")
		return ""
	}
	function rescan() { list.running = false; list.running = true }
	Process {
		id: list
		running: true
		command: ["ls", "-1", root.dir]
		stdout: StdioCollector {
			onStreamFinished: {
				const found = {}
				for (const f of text.split("\n")) if (f.endsWith(".png")) found[f.slice(0, -4)] = true
				root.have = found
			}
		}
	}
}
