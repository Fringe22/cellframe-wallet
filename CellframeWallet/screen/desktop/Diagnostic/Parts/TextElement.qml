import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"

RowLayout {
    id: root

    property alias title: title
    property alias content: content

    Layout.fillWidth: true
    spacing: 0

    Text {
        Layout.alignment: Qt.AlignLeft
        Layout.fillHeight: true
        id: title

        font: mainFont.dapFont.regular14
        color: currTheme.gray
        verticalAlignment: Qt.AlignVCenter
    }

    Text{
        Layout.alignment: Qt.AlignLeft
        Layout.fillHeight: true
        Layout.fillWidth: true
        id: content

        font: mainFont.dapFont.regular14
        color: currTheme.white
        elide: Text.ElideRight
        horizontalAlignment: Qt.AlignLeft
        verticalAlignment: Qt.AlignVCenter
    }
}   //
