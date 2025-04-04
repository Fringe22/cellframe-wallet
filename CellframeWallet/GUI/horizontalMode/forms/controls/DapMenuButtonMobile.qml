import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

ItemDelegate
{
    id: buttonDelegate

    width: guiApp.scale(180)
    height: guiApp.scale(40)

    property bool isPushed: mainButtonsList.currentIndex === index

    background: Rectangle {
        color: currTheme.backgroundElements
        radius: 20
        anchors.leftMargin: guiApp.scale(-10)
    }

    Image {
        id: backgroundImage
        width: buttonDelegate.width
        height: buttonDelegate.height
        visible: false
        source: "qrc:/horizontalMode/Resources/icons/" + pathTheme + "/bg-menuitem_active.png"
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: guiApp.scale(20)
        Item {
            id: ico
            width: guiApp.scale(18)
            height: guiApp.scale(18)
            Layout.alignment: Qt.AlignLeft
            Image {
                anchors.fill: parent
                source: "qrc:/horizontalMode/Resources/icons/" + pathTheme + "/" + modelData.bttnIco
            }
        }

        Text {
            id: buttonText
            anchors.left: ico.right
            anchors.leftMargin: guiApp.scale(15)
            text: modelData.name
            color: currTheme.textColor
        }
    }

    MouseArea
    {
        id: handler
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onEntered:
        {
            if(!buttonDelegate.isPushed)
            {
                backgroundImage.visible = true
                backgroundImage.source = "qrc:/horizontalMode/Resources/icons/" + pathTheme + "/bg-menuitem_hover.png"
            }
        }

        onExited:
        {
            if(!buttonDelegate.isPushed)
            {
                backgroundImage.visible = false
                backgroundImage.source = "qrc:/horizontalMode/Resources/icons/" + pathTheme + "/bg-menuitem_active.png"
            }
        }

        onClicked:
        {
            mainButtonsList.currentIndex = index;
            backgroundImage.visible = true
            backgroundImage.source = "qrc:/horizontalMode/Resources/icons/" + pathTheme + "/bg-menuitem_active.png"
        }
    }
    onIsPushedChanged:
    {
        backgroundImage.visible = isPushed ? true : false
    }
}
