import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml

import "qrc:/widgets"
import "../../"
import "../"
import qmlclipboard 1.0

DapMessagePopup
{
    id: root

    // Property to store transaction data as QVariantMap
    property var transactionData: ({})

    property alias dapButtonOk: buttonOk
    property alias dapButtonCancel: buttonCancel

    width: 400 * guiApp.scaleFactor
    height: 500 * guiApp.scaleFactor

    QMLClipboard
    {
        id: clipboard
    }

    contentItem: Item
    {
        anchors.fill: parent
        id: content

        // Close button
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
                root.close()
                modulesController.userTransactionApproved(false)
            }
        }

        // Title
        Text
        {
            id: title
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 32 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            font: mainFont.dapFont.medium16
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: transactionData.head || ""
        }

        // Scrollable content area
        ScrollView
        {
            id: scrollView
            anchors.top: title.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: buttonLayout.top
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            clip: true

            // Disable horizontal scrolling
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            contentData: ColumnLayout
            {
                id: listContent
                spacing: 8 * guiApp.scaleFactor
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 16 * guiApp.scaleFactor

                Repeater
                {
                    id: repeater
                    model: transactionData.body || []

                    delegate: RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 4 * guiApp.scaleFactor

                        property var itemData: modelData

                        // Name
                        Text
                        {
                            id: nameText
                            Layout.preferredWidth: 95 * guiApp.scaleFactor
                            Layout.minimumWidth: 70 * guiApp.scaleFactor
                            Layout.maximumWidth: 95 * guiApp.scaleFactor
                            text: itemData.name || ""
                            font: mainFont.dapFont.medium13
                            color: currTheme.gray
                            // wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignTop
                        }

                        // Info
                        DapBigText
                        {
                            Layout.preferredWidth: Math.min(textElement.implicitWidth, 200 * guiApp.scaleFactor)
                            Layout.maximumWidth: 200 * guiApp.scaleFactor
                            Layout.minimumWidth: 30 * guiApp.scaleFactor
                            Layout.minimumHeight: 20 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignVCenter
                            fullText: itemData.info || ""
                            textFont: mainFont.dapFont.regular13
                            textColor: itemData.copyButton !== true ? currTheme.white :
                                                                      isHover ? currTheme.lime : currTheme.white
                            horizontalAlign: Qt.AlignLeft
                            verticalAlign: Qt.AlignVCenter

                            onWidthChanged:
                            {
                                console.log("[INFO] DapBigText width:", width)
                                console.log("[INFO] Parent width:", parent.width)
                                console.log("[INFO] Available width:", parent.width - 95 - 80 - 16 - 12) // name - additionalInfo - copyButton - spacing
                            }

                            MouseArea
                            {
                                anchors.fill: parent
                                enabled: itemData.copyButton === true
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                onClicked:
                                {
                                    if (itemData.copyButton === true)
                                    {
                                        showInfoNotification("Copied", "check_icon.png")
                                        clipboard.setText(itemData.info || "")
                                    }
                                }
                            }
                        }

                        // Additional info
                        Text
                        {
                            id: additionalInfoText
                            Layout.preferredWidth: implicitWidth
                            Layout.alignment: Qt.AlignVCenter
                            text: itemData.additionalInfo || ""
                            font: mainFont.dapFont.regular13
                            color: currTheme.gray
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            visible: text !== ""

                            onWidthChanged:
                            {
                                console.log("[ADDITIONAL] Text:", text)
                                console.log("[ADDITIONAL] implicitWidth:", implicitWidth)
                                console.log("[ADDITIONAL] actual width:", width)
                                console.log("[ADDITIONAL] parent width:", parent.width)
                            }
                        }

                        // Copy button
                        Image
                        {
                            id: copyButton
                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                            Layout.preferredWidth: 16 * guiApp.scaleFactor
                            Layout.preferredHeight: 16 * guiApp.scaleFactor
                            Layout.maximumWidth: 16 * guiApp.scaleFactor
                            Layout.maximumHeight: 16 * guiApp.scaleFactor
                            width: 16 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            mipmap: true
                            visible: itemData.copyButton === true
                            source: imgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg":
                                                           pathResources + pathTheme + "/icons/other/copy_small.svg"

                            MouseArea
                            {
                                id: imgArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked:
                                {
                                    showInfoNotification("Copied", "check_icon.png")
                                    clipboard.setText(itemData.info || "")
                                }
                            }
                        }
                    }
                }
            }
        }

        // Button layout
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

            // Confirm transaction button
            DapButton
            {
                id: buttonOk

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Confirm Transaction")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    root.close()
                    modulesController.userTransactionApproved(true)
                }
            }

            // Cancel button
            DapButton
            {
                id: buttonCancel

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    root.close()
                    modulesController.userTransactionApproved(false)
                }
            }
        }
    }

    // Function to open popup with transaction data
    function openWithData(data)
    {
        transactionData = data
        root.open()
    }
}
