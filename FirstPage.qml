import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    allowedOrientations: Orientation.All
    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Theme.horizontalPageMargin
        spacing: Theme.paddingLarge
        Label {
            width: parent.width
            text: "Paketprüfung"
            color: Theme.highlightColor
            font.pixelSize: Theme.fontSizeLarge
            wrapMode: Text.Wrap
        }
        Label {
            width: parent.width
            text: "Labor A · Die Anwendung ist gestartet."
            wrapMode: Text.Wrap
        }
    }
}
