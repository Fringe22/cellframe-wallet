import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import QtQml
import "qrc:/widgets"

Item
{
    property alias backgroundImage: backgroundImage
    id: buttonDelegate

    width: parent.width
    height: showTab ? 52 * guiApp.scaleFactor : 0
    visible: showTab

    property bool isPushed: mainButtonsList.currentIndex === index

    signal pushPage(var pageUrl)
    property string pathScreen

    property real activeBackgroundWidth: 0

    Image {
        id: backgroundImage
        mipmap: true
        height: parent.height
        width: buttonDelegate.activeBackgroundWidth > 0 ? buttonDelegate.activeBackgroundWidth : implicitWidth
        anchors.top: parent.top
        anchors.left: parent.left
        opacity: isPushed? 1: 0
        source: pathResources + pathTheme + "/icons/other/bg-menuitem_active.png"
        sourceSize: Qt.size(170 * guiApp.scaleFactor, 52 * guiApp.scaleFactor)

        layer.enabled: true
        fillMode: Image.Stretch
        smooth: true

        Behavior on opacity { NumberAnimation { duration: 150 } }

        onStatusChanged: {
            if (status === Image.Ready && source.toString().indexOf("bg-menuitem_active") !== -1) {
                buttonDelegate.activeBackgroundWidth = implicitWidth
            }
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: 24 * guiApp.scaleFactor

        Image {
            id: ico
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            mipmap: true
            source: pathResources + pathTheme + "/icons/navigation/" + bttnIco

            layer.enabled: true
            antialiasing: true
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)
            smooth: true
        }

        Text {
            id: buttonText
            anchors.left: ico.right
            anchors.right: parent.right
            anchors.rightMargin: 16 * guiApp.scaleFactor
            anchors.leftMargin: 16 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            text: name
            color: currTheme.white
            font:mainFont.dapFont.regular13
            opacity: mainRowLayout.isCompact ? 0.0 : 1.0

            Behavior on opacity { NumberAnimation { duration: 150 } }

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
        target: mainWindow
        function onCheckWebRequest() {
            console.log(pathScreen, settingsScreenPath)
            if(pathScreen === settingsScreenPath)
            {
                if(!buttonDelegate.isPushed)
                {
                    mainButtonsList.currentIndex = index;
                    backgroundImage.source = pathResources + pathTheme + "/icons/other/bg-menuitem_active.png"
                    pushPage(page)
                }

                delay(400,function() {
                    openRequests()
                })
            }
        }

        function onOpenWalletScreen() {
            console.log(pathScreen, dashboardScreenPath)
            if(pathScreen === dashboardScreenPath)
            {
                if(!buttonDelegate.isPushed)
                {
                    mainButtonsList.currentIndex = index;
                    backgroundImage.source = pathResources + pathTheme + "/icons/other/bg-menuitem_active.png"
                    pushPage(page)
                }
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
                        backgroundImage.source = pathResources + pathTheme + "/icons/other/bg-menuitem_hover.png"
                    }
                })
            }

            if(mainRowLayout.canCompactLeftMenu) mainRowLayout.expandOrCompress(true)
        }

        onExited:
        {
            if(!buttonDelegate.isPushed)
            {
                backgroundImage.opacity = 0
            }

            if(mainRowLayout.canCompactLeftMenu) mainRowLayout.expandOrCompress(false)
        }

        onClicked:
        {
            mainButtonsList.currentIndex = index;
            backgroundImage.source = pathResources + pathTheme + "/icons/other/bg-menuitem_active.png"
            pushPage(page)
        }
    }
    onIsPushedChanged:
    {
        backgroundImage.opacity = isPushed ? 1 : 0
    }
}
