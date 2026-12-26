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
	// The file is read in the background: true once its contents are in items and extra (or it turned out not to exist).
	property bool ready: false
	FileView {
		id: file
		path: (Quickshell.env("XDG_DATA_HOME") || (Quickshell.env("HOME") + "/.local/share")) + "/wacos/" + root.name + ".json"
		blockLoading: true
		printErrors: false
		onLoaded: root.ready = true
		onLoadFailed: root.ready = true
		onAdapterUpdated: if (root.ready) writeAdapter()
		JsonAdapter {
			id: store
			property var items: []
			property var extra: ({})
		}
	}
}
