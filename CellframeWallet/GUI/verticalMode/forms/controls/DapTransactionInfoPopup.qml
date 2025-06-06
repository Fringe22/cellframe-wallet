import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import qmlclipboard 1.0
import "qrc:/widgets"
import "../controls"

DapBottomScreen
{
    id: root

    heightForm: 500 * guiApp.scaleFactor
    header.text: logicMainApp.transactionData.head || qsTr("Transaction Details")
    backButton.visible: false

    onClosedClicked:
    {
        modulesController.userTransactionApproved(false)
    }

    dataItem: ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        // Scrollable content area
        ScrollView
        {
            id: scrollView
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 4 * guiApp.scaleFactor
            Layout.bottomMargin: 16 * guiApp.scaleFactor
            clip: true

            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            contentData: ColumnLayout
            {
                id: listContent
                spacing: 16 * guiApp.scaleFactor
                width: scrollView.width - 16 * guiApp.scaleFactor

                Repeater
                {
                    id: repeater
                    model: logicMainApp.transactionData.body || []

                    delegate: RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 4 * guiApp.scaleFactor

                        property var itemData: modelData

                        // Field name
                        Text
                        {
                            Layout.preferredWidth: 110 * guiApp.scaleFactor
                            Layout.minimumWidth: 80 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignVCenter
                            text: itemData.name || ""
                            font: mainFont.dapFont.medium14
                            color: currTheme.gray
                            // wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignVCenter
                        }

                        // Info value (clickable for copy)
                        DapBigText
                        {
                            Layout.preferredWidth: textElement.implicitWidth
                            Layout.maximumWidth: 200 * guiApp.scaleFactor
                            Layout.minimumHeight: 20 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignVCenter
                            fullText: itemData.info || ""
                            textFont: mainFont.dapFont.medium14
                            textColor: itemData.copyButton !== true ? currTheme.white :
                                                                      isHover ? currTheme.lime : currTheme.white
                            horizontalAlign: Qt.AlignLeft
                            verticalAlign: Qt.AlignVCenter
                            
                            MouseArea
                            {
                                anchors.fill: parent
                                enabled: itemData.copyButton === true
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                
                                onClicked:
                                {
                                    if (itemData.copyButton === true)
                                    {
                                        mainWindow.infoItem.showInfo(
                                                    mainWindow.width*0.5,
                                                    8 * guiApp.scaleFactor,
                                                    qsTr("Copied"),
                                                    pathResources + pathTheme + "/icons/other/check_icon.png")
                                    }
                                }
                            }
                        }

                        // Additional info
                        Text
                        {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 50 * guiApp.scaleFactor
                            Layout.alignment: Qt.AlignVCenter
                            text: itemData.additionalInfo || ""
                            font: mainFont.dapFont.regular14
                            color: currTheme.gray
                            wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignLeft
                            visible: text !== ""
                        }
                        // Copy button
                        Image
                        {
                            Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                            Layout.preferredWidth: 16 * guiApp.scaleFactor
                            Layout.preferredHeight: 16 * guiApp.scaleFactor
                            Layout.maximumWidth: 16 * guiApp.scaleFactor
                            Layout.maximumHeight: 16 * guiApp.scaleFactor
                            width: 16 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            mipmap: true
                            visible: itemData.copyButton === true
                            source: imgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover.svg":
                                                           pathResources + pathTheme + "/icons/other/copy.svg"

                            MouseArea
                            {
                                id: imgArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked:
                                {
                                    mainWindow.infoItem.showInfo(
                                                mainWindow.width*0.5,
                                                8 * guiApp.scaleFactor,
                                                qsTr("Copied"),
                                                pathResources + pathTheme + "/icons/other/check_icon.png")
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
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor

            // Cancel button
            DapButton
            {
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Cancel")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    modulesController.userTransactionApproved(false)
                    dapBottomPopup.hide()
                }
            }

            // Confirm button
            DapButton
            {
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Confirm Transaction")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    modulesController.userTransactionApproved(true)
                    dapBottomPopup.hide()
                }
            }
        }
    }

    // Function to open popup with transaction data
    function openWithData(data)
    {
        logicMainApp.transactionData = data
        dapBottomPopup.show(pathForms + "/controls/DapTransactionInfoPopup.qml")
    }
} 
