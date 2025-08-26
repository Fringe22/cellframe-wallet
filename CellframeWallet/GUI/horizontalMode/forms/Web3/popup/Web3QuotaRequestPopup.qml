import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml

import "qrc:/widgets"
import "../../../"
import "../../"
import "../../controls"

DapMessagePopup
{
    id: root

    // Property to store quota request data
    property var quotaRequestData: ({})
    
    // Property to store request index for response handling
    property int requestIndex: -1
    
    // Aliases for buttons
    property alias dapButtonApprove: buttonApprove
    property alias dapButtonReject: buttonReject

    width: 450 * guiApp.scaleFactor
    height: 350 * guiApp.scaleFactor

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
                var handshakeId = quotaRequestData.id || "";
                if (handshakeId !== "") {
                    web3Module.userHandshake(false, handshakeId);
                } else {
                    console.warn("[Web3QuotaRequestPopup] No handshake ID available for close action");
                }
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
            text: qsTr("Web3 Quota Request")
        }

        // Main request text
        Text
        {
            id: requestText
            anchors.top: title.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            font: mainFont.dapFont.regular14
            color: currTheme.white
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: qsTr("Application %1 requests quota for using (%2) commands").arg(quotaRequestData.applicationName || "Unknown").arg(quotaRequestData.commandsCount || 0)
        }

        // Details section
        Rectangle
        {
            id: detailsSection
            anchors.top: requestText.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: buttonLayout.top
            anchors.topMargin: 20 * guiApp.scaleFactor
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            anchors.bottomMargin: 20 * guiApp.scaleFactor
            
            color: "transparent"
            border.color: currTheme.gray
            border.width: 1 * guiApp.scaleFactor
            radius: 8 * guiApp.scaleFactor

            ColumnLayout
            {
                anchors.fill: parent
                anchors.margins: 16 * guiApp.scaleFactor
                spacing: 12 * guiApp.scaleFactor

                // Public Key row
                RowLayout
                {
                    Layout.fillWidth: true
                    
                    Text
                    {
                        Layout.minimumWidth: 80 * guiApp.scaleFactor
                        text: qsTr("Public Key:")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    DapBigText
                    {
                        Layout.fillWidth: true
                        fullText: quotaRequestData.publicKey || ""
                        textFont: mainFont.dapFont.regular12
                        textColor: currTheme.white
                        horizontalAlign: Qt.AlignLeft
                        verticalAlign: Qt.AlignVCenter
                    }
                }

                // ID row
                RowLayout
                {
                    Layout.fillWidth: true
                    
                    Text
                    {
                        Layout.minimumWidth: 80 * guiApp.scaleFactor
                        text: qsTr("ID:")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    DapBigText
                    {
                        Layout.fillWidth: true
                        fullText: quotaRequestData.id || ""
                        textFont: mainFont.dapFont.regular12
                        textColor: currTheme.white
                        horizontalAlign: Qt.AlignLeft
                        verticalAlign: Qt.AlignVCenter
                    }
                }

                // Commands row
                RowLayout
                {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    
                    Text
                    {
                        Layout.minimumWidth: 80 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignTop
                        text: qsTr("Commands:")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                        verticalAlignment: Text.AlignTop
                    }
                    
                    Text
                    {
                        Layout.fillWidth: true
                        text: (quotaRequestData.commands || []).join(", ") || qsTr("No commands specified")
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                        wrapMode: Text.WordWrap
                        verticalAlignment: Text.AlignTop
                    }
                }

                // Site row
                RowLayout
                {
                    Layout.fillWidth: true
                    
                    Text
                    {
                        Layout.minimumWidth: 80 * guiApp.scaleFactor
                        text: qsTr("Site:")
                        font: mainFont.dapFont.medium12
                        color: currTheme.gray
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    Text
                    {
                        Layout.fillWidth: true
                        text: quotaRequestData.site || qsTr("Unknown")
                        font: mainFont.dapFont.regular12
                        color: currTheme.white
                        verticalAlignment: Text.AlignVCenter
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

            // Approve button
            DapButton
            {
                id: buttonApprove

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Approve")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    root.close()
                    var handshakeId = quotaRequestData.id || "";
                    if (handshakeId !== "") {
                        web3Module.userHandshake(true, handshakeId);
                    } else {
                        console.warn("[Web3QuotaRequestPopup] No handshake ID available for approval");
                    }
                }
            }

            // Reject button
            DapButton
            {
                id: buttonReject

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Reject")
                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    root.close()
                    var handshakeId = quotaRequestData.id || "";
                    if (handshakeId !== "") {
                        web3Module.userHandshake(false, handshakeId);
                    } else {
                        console.warn("[Web3QuotaRequestPopup] No handshake ID available for rejection");
                    }
                }
            }
        }
    }

    // Function to open popup with quota request data
    function openWithData(data)
    {
        quotaRequestData = data
        requestIndex = data.index || -1
        root.open()
    }
}
