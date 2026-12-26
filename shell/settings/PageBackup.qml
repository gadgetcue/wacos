import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../controls"

// Settings Backup: a copy of every choice made in System Settings, and putting one back.
ColumnLayout {
	id: bp
	property var win
	spacing: 0
	SetData { id: kept; topic: "backups" }
	SetGroup {
		atTop: true
		note: "A backup holds your settings: appearance, Dock, menu bar, keyboard, pointer, shortcuts and login items. It does not hold your files or apps. Backups are kept in Documents, in the folder “WacOS Backups”."
		SetRow { first: true; label: "Back up your settings now"; WButton { primary: true; text: kept.busy ? "One moment…" : "Back Up"; enabled: !kept.busy; onClicked: kept.act(["backup"]) } }
	}
	SetError { text: kept.error }
	SetGroup {
		title: "Backups"
		Repeater {
			model: kept.info.list || []
			SetRow {
				id: br
				required property var modelData
				required property int index
				first: index === 0
				label: Qt.formatDateTime(new Date(modelData.time * 1000), "d MMMM yyyy, h:mm AP")
				SetAsk { text: "Restore…"; sure: "Replace My Settings"; enabled: !kept.busy; onConfirmed: kept.act(["restore", br.modelData.path]) }
			}
		}
		SetRow { visible: (kept.info.list || []).length === 0; first: true; label: kept.ready ? "There are no backups yet" : "Looking…" }
		SetRow { visible: (kept.info.list || []).length > 0; label: "Folder"; WButton { text: "Show in Finder"; onClicked: Shell.run(["wacos-app", "files", Quickshell.env("HOME") + "/Documents/WacOS Backups"]) } }
	}
}
