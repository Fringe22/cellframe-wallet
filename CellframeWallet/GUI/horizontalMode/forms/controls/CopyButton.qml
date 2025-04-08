import QtQuick 2.4
import QtQuick.Controls 2.5
import "qrc:/widgets"
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import QtQml

Item
{
    id: root
    width: 16 * guiApp.scaleFactor
    height: 17 * guiApp.scaleFactor

    signal copyClicked()

    Image
    {
        id:networkAddressCopyButtonImage
        width: parent.width
        height: parent.height
        mipmap: true
        source: mouseArea.containsMouse ? "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/copy_hover.svg":
                                          "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/copy.svg"
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked:
        {
            dapMainWindow.infoItem.showInfo(
                        0,0,
                        dapMainWindow.width*0.5,
                        8 * guiApp.scaleFactor,
                        qsTr("Address copied"),
                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")
            copyClicked()
        }
    }
}
