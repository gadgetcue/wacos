import QtQuick
import Quickshell
import Quickshell.Io

// A small saved file for one app: ~/.local/share/wacos/<name>.json holding { items: [...] , extra: {...} }.
Item {
	id: root
	property string name: "data"
	property alias items: store.items
	property alias extra: store.extra
	function save() { file.writeAdapter() }
	FileView {
		id: file
		path: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/wacos/" + root.name + ".json"
		blockLoading: true
		printErrors: false
		onAdapterUpdated: writeAdapter()
		JsonAdapter {
			id: store
			property var items: []
			property var extra: ({})
		}
	}
}
