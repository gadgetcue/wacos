import QtQuick
import ".."

// What a widget says when it has nothing to show.
Para { x: 16; width: parent ? parent.width - 32 : 100; height: 54; px: 12.5; color: WidgetStore.dim; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
