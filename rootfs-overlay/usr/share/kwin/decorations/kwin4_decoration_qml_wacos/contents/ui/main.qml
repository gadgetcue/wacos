// WacOS window frame: three round buttons on the left, a centred title,
// rounded top corners and a soft shadow.
import QtQuick
import QtQuick.Effects
import org.kde.kwin.decoration

Decoration {
    id: root
    alpha: true

    readonly property bool max: decoration.client.maximized
    readonly property bool active: decoration.client.active
    readonly property int titleHeight: 30
    readonly property int corner: max ? 0 : 12
    readonly property int shadow: max ? 0 : 36
    readonly property color barColor: options.titleBarColor
    readonly property bool darkBar: (barColor.r * 0.299 + barColor.g * 0.587 + barColor.b * 0.114) < 0.5

    DecorationOptions { id: options; deco: decoration }

    function layout() {
        borders.setBorders(0)
        borders.setTitle(titleHeight)
        maximizedBorders.setBorders(0)
        maximizedBorders.setTitle(titleHeight)
        padding.setAllBorders(shadow)
        extendedBorders.setAllBorders(max ? 0 : 6) // invisible resize edge
    }
    Component.onCompleted: layout()
    onMaxChanged: layout()

    Item {
        id: frame
        anchors { fill: parent; margins: root.shadow }

        RectangularShadow {
            visible: !root.max
            anchors.fill: parent
            radius: root.corner
            blur: root.active ? 44 : 26
            spread: 0
            offset.y: root.active ? 14 : 8
            color: Qt.rgba(0, 0, 0, root.active ? 0.42 : 0.24)
        }

        // Title bar with rounded top corners only.
        Item {
            id: bar
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: root.titleHeight
            clip: true
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: parent.height + root.corner
                radius: root.corner
                color: root.barColor
                border.width: root.max ? 0 : 1
                border.color: root.darkBar ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.14)
            }

            Text {
                anchors { verticalCenter: parent.verticalCenter; left: lights.right; right: parent.right; leftMargin: 8; rightMargin: lights.width + 20 }
                horizontalAlignment: Text.AlignHCenter
                text: decoration.client.caption
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.darkBar ? "#f5f5f7" : "#1c1c1f"
                opacity: root.active ? 0.92 : 0.45
                font { family: "Inter"; pixelSize: 13; weight: Font.DemiBold }
            }

            Row {
                id: lights
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 8
                property bool hovered: closeBtn.hovered || minBtn.hovered || maxBtn.hovered
                Light { id: closeBtn; buttonType: DecorationOptions.DecorationButtonClose; tint: "#ff5f57"; glyph: "x" }
                Light { id: minBtn; buttonType: DecorationOptions.DecorationButtonMinimize; tint: "#febc2e"; glyph: "-" }
                Light { id: maxBtn; buttonType: DecorationOptions.DecorationButtonMaximizeRestore; tint: "#28c840"; glyph: "+" }
            }
            Component.onCompleted: decoration.installTitleItem(bar)
        }
    }

    component Light: DecorationButton {
        id: light
        property color tint
        property string glyph
        width: 13; height: 13
        opacity: enabled ? 1 : 0.4
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: (root.active || lights.hovered) ? light.tint : (root.darkBar ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16))
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.14)
            scale: light.pressed ? 0.9 : 1
        }
        // Symbols show while the pointer is over the group.
        Item {
            anchors.centerIn: parent
            width: 7; height: 7
            visible: lights.hovered
            opacity: 0.62
            Rectangle { visible: light.glyph !== "x"; anchors.centerIn: parent; width: 7; height: 1.4; radius: 0.7; color: "#000000" }
            Rectangle { visible: light.glyph === "+"; anchors.centerIn: parent; width: 1.4; height: 7; radius: 0.7; color: "#000000" }
            Rectangle { visible: light.glyph === "x"; anchors.centerIn: parent; width: 8; height: 1.4; radius: 0.7; rotation: 45; color: "#000000" }
            Rectangle { visible: light.glyph === "x"; anchors.centerIn: parent; width: 8; height: 1.4; radius: 0.7; rotation: -45; color: "#000000" }
        }
    }
}
