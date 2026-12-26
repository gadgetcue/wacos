import QtQuick
import QtQuick.Dialogs
import QtCore

// The file chooser behind "Add Photo…".
Item {
	signal picked(string path)
	function open() { dialog.open() }
	FileDialog {
		id: dialog
		title: "Choose a wallpaper"
		currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
		nameFilters: ["Pictures (*.jpg *.jpeg *.png *.bmp *.webp)", "All files (*)"]
		onAccepted: parent.picked(decodeURIComponent(String(selectedFile).replace("file://", "")))
	}
}
