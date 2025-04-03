import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3

ColumnLayout {

    property alias value: value.text
    property alias name: name.text

    Layout.preferredHeight: guiApp.scale(81)
    Layout.preferredWidth: guiApp.scale(151)

    spacing: guiApp.scale(6)

    Text{
        Layout.topMargin: guiApp.scale(16)
        Layout.alignment: Qt.AlignHCenter
        id: value
        color: currTheme.white;
        font: mainFont.dapFont.medium20
        horizontalAlignment: Text.AlignHCenter
    }

    Text{
        Layout.bottomMargin: guiApp.scale(17)
        Layout.alignment: Qt.AlignHCenter
        id: name
        color: currTheme.gray
        font: mainFont.dapFont.regular14
        horizontalAlignment: Text.AlignHCenter
    }
}
