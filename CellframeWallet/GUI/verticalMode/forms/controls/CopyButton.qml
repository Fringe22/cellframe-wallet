import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import QtQml 2.12

import "qrc:/widgets"

Item
{
    id: root
    width: 17 * guiApp.scaleFactor
    height: 18 * guiApp.scaleFactor

    property string popupText: ""

    signal copyClicked()

    DapImageRender
    {
        id:networkAddressCopyButtonImage
        width: parent.width
        height: parent.height
        source: mouseArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg":
                                          pathResources + pathTheme + "/icons/other/copy.svg"
        sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
//        source: mouseArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg":
//                                          pathResources + pathTheme + "/icons/other/copy.svg"
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked:
        {
//            print("CopyButton onClicked")
            mainWindow.infoItem.showInfo(
                        0,0,
                        popupText,
                        pathResources + pathTheme + "/icons/other/Verified.svg")

            copyClicked()
        }
    }
}
