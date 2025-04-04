import QtQuick 2.9
import Qt5Compat.GraphicalEffects
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import QtQml 2.12
import "qrc:/widgets"

Item
{
    id: buttonDelegate

    width: 180 * guiApp.scaleFactor
    height: showTab ? 52 * guiApp.scaleFactor : 0
    visible: showTab

    property bool isPushed: mainButtonsList.currentIndex === index

    signal pushPage(var pageUrl)
    property string pathScreen

    DapImageRender {
        id: backgroundImage
        anchors.fill: parent
        anchors.rightMargin: 10 * guiApp.scaleFactor
        opacity: isPushed? 1: 0
        source: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/bg-menuitem_active.png"

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 24 * guiApp.scaleFactor

//        Item {
//            id: ico
//            width: 16
//            height: 16
//            anchors.left: parent.left
//            anchors.verticalCenter: parent.verticalCenter
            DapImageRender {
                id: ico
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
//                innerWidth: parent.width
//                innerHeight: parent.height
                source: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/navigation/" + bttnIco
                sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
            }
//        }

        Text {
            id: buttonText
            anchors.left: ico.right
            anchors.right: parent.right
            anchors.rightMargin: 16 * guiApp.scaleFactor
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            text: name
            elide: Text.ElideMiddle
            color: currTheme.white
            font:mainFont.dapFont.regular13

            DapCustomToolTip{
                visible: handler.containsMouse ?  buttonText.implicitWidth > buttonText.width ? true : false : false
                contentText: buttonText.text
                textFont: buttonText.font
                onVisibleChanged: updatePos()
            }
        }
    }
    Timer {
        id: timer
    }

    function delay(delayTime, cb) {
        timer.interval = delayTime;
        timer.repeat = false;
        timer.triggered.connect(cb);
        timer.start();
    }

    Connections
    {
        target: dapMainWindow
        onCheckWebRequest:{
            if(page === settingsScreenPath)
            {
                if(!buttonDelegate.isPushed)
                {
                    mainButtonsList.currentIndex = index;
                    backgroundImage.source = "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/bg-menuitem_active.png"
                    pushPage(page)
                }

                delay(400,function() {
                    openRequests()
                })

            }
        }
    }

    MouseArea
    {
        id: handler
        anchors.fill: parent
        hoverEnabled: true

        onEntered:
        {
            if(!buttonDelegate.isPushed)
            {
                delay(300,function() {
                    if(handler.containsMouse && !buttonDelegate.isPushed)
                    {
                        backgroundImage.opacity = 1
                        backgroundImage.source = "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/bg-menuitem_hover.png"
                    }
                })
            }
        }

        onExited:
        {
            if(!buttonDelegate.isPushed)
            {
                backgroundImage.opacity = 0
            }
        }

        onClicked:
        {
            mainButtonsList.currentIndex = index;
            backgroundImage.source = "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/bg-menuitem_active.png"
            pushPage(page)
        }
    }
    onIsPushedChanged:
    {
        backgroundImage.opacity = isPushed ? 1 : 0
    }
}
