import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../"
import "../"


DapMessagePopup {

//    property alias currentVersion: currentVersion
//    property alias lastVersion: lastVersion
    property bool isCheckLayout: true
    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

    property alias textMessage: otherText
    property alias titleText: title

    property bool isNeedInstallNode: false

    id: root

    width: 298 * guiApp.scaleFactor
    height: 234 * guiApp.scaleFactor

    Timer {
        id: urlCheckTimeout
        interval: 60000
        running: isCheckLayout && !settingsModule.isNodeUrlUpdated
        onTriggered: {
            console.warn("[DapNodeVersionPopup] URL check timeout (60s) - closing popup");
            if (isCheckLayout)
                rotateAnimation.stop();
            root.close();
            signalAccept(false);
        }
    }

    contentItem: Item{
        anchors.fill: parent
        id: content

        HeaderButtonForRightPanels
        {
            id: closeButton
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 9 * guiApp.scaleFactor
            anchors.rightMargin: 10 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
            hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
            onClicked:
            {
                if(isCheckLayout)
                    rotateAnimation.stop()

                root.close()
                signalAccept(false)
            }
        }

        ColumnLayout {
            id: contentLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: (buttonLayout.visible || checkLayout.visible) ? 
                           (buttonLayout.visible ? buttonLayout.top : checkLayout.top) : 
                           parent.bottom
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.topMargin: 24 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                Layout.preferredHeight: 0
            }

            Text {
                id: title
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.minimumHeight: 0
                Layout.maximumHeight: contentLayout.height * 0.4
                font: mainFont.dapFont.medium18
                color: currTheme.white
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            Text {
                id: otherText
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
                Layout.minimumHeight: 0
                Layout.maximumHeight: contentLayout.height * 0.5
                font: mainFont.dapFont.medium14
                color: currTheme.white
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 5
                elide: Text.ElideRight
            }

            Item {
                Layout.fillHeight: true
                Layout.minimumHeight: 0
            }
        }

        RowLayout
        {
            id: checkLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor
            visible: isCheckLayout && !settingsModule.isNodeUrlUpdated

            Item {
                Layout.fillWidth: true
            }
            Image
            {
                id: loadImage
                mipmap: true
                source: pathResources + pathTheme + "/icons/other/loader_orange.svg"
                width: 24 * guiApp.scaleFactor
                height: 24 * guiApp.scaleFactor

                Behavior on rotation {NumberAnimation{duration: 1000}}



                RotationAnimator
                {
                    id: rotateAnimation
                    target: loadImage
                    from: 0
                    to: 360
                    duration: 1000
                    loops: Animation.Infinite
                    running: loadImage.visible

                    onRunningChanged: if(!running) loadImage.rotation = 0
                }
            }

            Text
            {
                text: qsTr("Checking the node link.")
                color: currTheme.white
                font: mainFont.dapFont.regular14
                verticalAlignment: Text.AlignVCenter
            }

            Item {
                Layout.fillWidth: true
            }
        }

        RowLayout
        {
            id: buttonLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor
            visible: (!isCheckLayout) || (isCheckLayout && settingsModule.isNodeUrlUpdated)

            DapButton
            {
                id:buttonOk

                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Ok")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    if(isCheckLayout)
                        rotateAnimation.stop()

                    root.close()
                    signalAccept(true)
                }
            }

            DapButton
            {
                id:buttonCancel

                visible: false
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    if(isCheckLayout)
                        rotateAnimation.stop()

                    root.close()
                    signalAccept(false)
                }
            }
        }
    }

    function smartOpenVersion(_title, _currentVersion, _lastVersion, _otherText)
    {
        if(rootWindow.loadScreen.visible)
            return;

        title.text = _title

        if(_otherText === "")
        {
            content.state = "HAS_UPDATE"
            currentVersion.text = _currentVersion
            lastVersion.text = _lastVersion
        }
        else
        {
            content.state = "OTHER"
            otherText.text = _otherText
        }
        if(isCheckLayout)
            rotateAnimation.start()

        root.open()
    }
}
