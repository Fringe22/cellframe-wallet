import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

ColumnLayout
{
    id: main
    property alias text: textItem.text
    property bool current: true
    property int margin: guiApp.scale(26)
    spacing: guiApp.scale(10)

    height: guiApp.scale(42)

    signal itemClicked()

    Text
    {
        id: textItem
        Layout.topMargin: guiApp.scale(12)
        Layout.fillHeight: true
        Layout.leftMargin: margin
        Layout.rightMargin: margin
        font: mainFont.dapFont.bold14
        color: current ? currTheme.white : currTheme.gray
        verticalAlignment: Qt.AlignVCenter

        MouseArea
        {
            anchors.fill: parent

            onClicked:
            {
                itemClicked()
            }
        }
    }

    Rectangle
    {
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: guiApp.scale(1)
        Layout.minimumHeight: guiApp.scale(2)
        radius: 8
        width: textItem.width + margin*2
        color: current ? currTheme.lime : "transparent"
    }
}
