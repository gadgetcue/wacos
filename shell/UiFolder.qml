import QtQuick
import Qt.labs.folderlistmodel
import "lib/Paths.js" as Paths

// A FolderListModel given a plain path. Set "path", not "folder": a name with "#", "?" or "%" only
// works when the folder is set after the model is complete, and encoded twice (see Paths.js).
FolderListModel {
	id: model
	property string path: ""
	Component.onCompleted: folder = Qt.binding(() => Paths.folder(model.path))
}
