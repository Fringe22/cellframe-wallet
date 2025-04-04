import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "../../controls"
import "qrc:/widgets"

Item
{
    property string headerName: ""
    property bool exitToRoot: false

    Layout.fillWidth: true
    height: 42 * guiApp.scaleFactor

    signal closePage()

    HeaderButtonForRightPanels
    {
        id: itemButtonClose
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 16 * guiApp.scaleFactor

        height: 20 * guiApp.scaleFactor
        width: 20 * guiApp.scaleFactor
        heightImage: 20 * guiApp.scaleFactor
        widthImage: 20 * guiApp.scaleFactor

        normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
        hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"

        onClicked:
        {
            closePage()

            if (exitToRoot)
                navigator.popPage()
            else
                root.dapRightPanel.pop()
        }
    }

    Text
    {
        id: textHeader
        text: headerName
        verticalAlignment: Qt.AlignLeft
        anchors.left: itemButtonClose.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 10 * guiApp.scaleFactor

        font: mainFont.dapFont.bold14
        color: currTheme.white
    }
}
