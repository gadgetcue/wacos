import QtQuick

Rectangle {
    color: "#1e1f24"
    function onActivate() {}
    function onLeave() {}
    Column {
        anchors.centerIn: parent
        spacing: 14
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Installing WacOS"; color: "#f5f5f7"; font { family: "Inter Variable"; pixelSize: 28; weight: Font.Bold } }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Mac, Windows, Android and Linux apps on one desktop."; color: "#b9bbc6"; font { family: "Inter Variable"; pixelSize: 15 } }
    }
}
