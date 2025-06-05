import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

import "qrc:/widgets"

Popup {
    id: dialog

    signal signalAccept(var accept)
    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

    width: 300 * guiApp.scaleFactor
    height: 200 * guiApp.scaleFactor

    parent: Overlay.overlay
    x: (parent.width - width) * 0.5

    // Calculate Y position to keep popup visible when keyboard appears
    y: {
        var availableHeight = parent.height - rootWindow.safeAreaBottom - rootWindow.safeAreaTop;
        var popupY = Math.max(rootWindow.safeAreaTop + 20 * guiApp.scaleFactor, (availableHeight - height) * 0.5 + rootWindow.safeAreaTop);

        // Ensure popup doesn't go below the visible area
        var maxY = parent.height - rootWindow.safeAreaBottom - height - 20 * guiApp.scaleFactor;
        return Math.min(popupY, maxY);
    }

    modal: true

    closePolicy: Popup.NoAutoClose

    // Smooth animation for iOS keyboard
    Behavior on y {
        enabled: rootWindow.isMobile && Qt.platform.os === "ios"
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutQuad
        }
    }

    background: Rectangle {
        border.width: 0
        radius: 16
        color: currTheme.mainBackground
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 10 * guiApp.scaleFactor

        Text {
            id: dapContentTitle
            Layout.fillWidth: true
            //            Layout.margins: 10
            Layout.leftMargin: 5 * guiApp.scaleFactor
            Layout.rightMargin: 5 * guiApp.scaleFactor
            Layout.topMargin: 5 * guiApp.scaleFactor
            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            id: dapContentText
            Layout.fillWidth: true
            Layout.margins: 5 * guiApp.scaleFactor
            font: mainFont.dapFont.regular14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.margins: 10 * guiApp.scaleFactor
            Layout.bottomMargin: 20 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor

            DapButton {
                id: buttonOk

                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Ok")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    dialog.close();
                    signalAccept(true);
                }
            }

            DapButton {
                id: buttonCancel

                visible: false
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    dialog.close();
                    signalAccept(false);
                }
            }
        }
    }

    function smartOpen(title, contentText) {
        dapContentTitle.text = title;
        dapContentText.text = contentText;
        dialog.open();
    }
}
