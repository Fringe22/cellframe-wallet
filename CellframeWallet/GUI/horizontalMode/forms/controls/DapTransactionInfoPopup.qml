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

                Repeater
                {
                    id: repeater
                    model: transactionData.body || []

                    delegate:
                    Rectangle
                    {
                        property var itemData: modelData

                        Layout.fillWidth: true
                        // Auto height: one row for single value, N rows for array-like
                        height: (hasMultiple ? Math.max(1, infoArray.length) : 1) * (24 * guiApp.scaleFactor)

                        color: "transparent"
                        // for debug
                        // border.color: "green"
                        // border.width: 1 * guiApp.scaleFactor

                        // Prepare array-like data for QJsonArray/QStringList/QVariantList
                        readonly property var infoArray: (function(){
                            var v = itemData.info;
                            if(Array.isArray(v)) return v;
                            if(v !== null && v !== undefined && typeof v !== "string" && v.length !== undefined) {
                                var res = [];
                                for(var i=0; i<v.length; ++i) res.push(v[i]);
                                return res;
                            }
                            return [];
                        })()
                        readonly property bool hasMultiple: infoArray.length > 0
                        readonly property int nameColumnWidth: 95 * guiApp.scaleFactor

                        // Single-line variant (info is string)
                        RowLayout
                        {
                            id: singleRow
                            anchors.fill: parent
                            spacing: 4 * guiApp.scaleFactor
                            visible: !hasMultiple

                            // Name
                            Text
                            {
                                id: nameText
                                Layout.minimumWidth: nameColumnWidth
                                Layout.maximumWidth: nameColumnWidth
                                text: itemData.name || ""
                                font: mainFont.dapFont.medium13
                                color: currTheme.gray
                                verticalAlignment: Text.AlignTop
                            }

                            // Info
                            DapBigText
                            {
                                Layout.fillHeight: true
                                Layout.alignment: Qt.AlignLeft
                                Layout.preferredWidth: textElement.implicitWidth
                                Layout.maximumWidth: parent.width
                                                    - nameColumnWidth
                                                    - (additionalInfoText.visible ? Math.min(additionalInfoText.implicitWidth, 100 * guiApp.scaleFactor) : 0)
                                                    - (copyButton.visible ? copyButton.implicitWidth : 0)
                                                    - (parent.spacing * (2 + (additionalInfoText.visible ? 1 : 0) + (copyButton.visible ? 1 : 0)))

                                // Preserve 0/false values, stringify non-null values
                                fullText: (itemData.info === null || itemData.info === undefined) ? "" : String(itemData.info)
                                textFont: mainFont.dapFont.regular13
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
                                        if(itemData.copyButton === true)
                                        {
                                            showInfoNotification("Copied", "check_icon.png")
                                            clipboard.setText((itemData.info === null || itemData.info === undefined) ? "" : String(itemData.info))
                                        }
                                    }
                                }
                            }

                            // Additional info
                            Text
                            {
                                id: additionalInfoText
                                Layout.maximumWidth: 100 * guiApp.scaleFactor
                                Layout.alignment: Qt.AlignVCenter
                                text: itemData.additionalInfo || ""
                                font: mainFont.dapFont.regular13
                                color: currTheme.gray
                                verticalAlignment: Text.AlignVCenter
                                horizontalAlignment: Text.AlignLeft
                                elide: Text.ElideRight
                                visible: text !== ""
                            }

                            // Copy button
                            Image
                            {
                                id: copyButton
                                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                Layout.maximumWidth: 16 * guiApp.scaleFactor
                                Layout.maximumHeight: 16 * guiApp.scaleFactor
                                Layout.minimumWidth: 16 * guiApp.scaleFactor
                                Layout.minimumHeight: 16 * guiApp.scaleFactor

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
                                        clipboard.setText((itemData.info === null || itemData.info === undefined) ? "" : String(itemData.info))
                                    }
                                }
                            }
                            Item
                            {
                                Layout.fillWidth: true
                            }
                        }

                        // Multi-line variant (info is array) - duplicate UI for each element
                        ColumnLayout
                        {
                            id: multiRows
                            anchors.fill: parent
                            spacing: 4 * guiApp.scaleFactor
                            visible: hasMultiple

                            Repeater
                            {
                                model: infoArray

                                delegate: RowLayout
                                {
                                    spacing: 4 * guiApp.scaleFactor

                                    Text
                                    {
                                        Layout.minimumWidth: nameColumnWidth
                                        Layout.maximumWidth: nameColumnWidth
                                        text: index === 0 ? (itemData.name || "") : ""
                                        font: mainFont.dapFont.medium13
                                        color: currTheme.gray
                                        verticalAlignment: Text.AlignTop
                                    }

                                    // Info for each element
                                    DapBigText
                                    {
                                        Layout.fillHeight: true
                                        Layout.alignment: Qt.AlignLeft
                                        Layout.preferredWidth: textElement.implicitWidth
                                        Layout.maximumWidth: multiRows.width - nameColumnWidth
                                                             - (multyAdditionalInfoText.visible ? Math.min(multyAdditionalInfoText.implicitWidth, 100 * guiApp.scaleFactor) : 0)
                                                             - (miltyCopyButton.visible ? miltyCopyButton.implicitWidth : 0)
                                                             - (parent.spacing * (2 + (multyAdditionalInfoText.visible ? 1 : 0) + (miltyCopyButton.visible ? 1 : 0)))

                                        // Preserve 0/false values, stringify non-null values
                                        fullText: (modelData === null || modelData === undefined) ? "" : String(modelData)
                                        textFont: mainFont.dapFont.regular13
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
                                                if(itemData.copyButton === true)
                                                {
                                                    showInfoNotification("Copied", "check_icon.png")
                                                    clipboard.setText((modelData === null || modelData === undefined) ? "" : String(modelData))
                                                }
                                            }
                                        }
                                    }

                                    Text
                                    {
                                        id: multyAdditionalInfoText
                                        Layout.alignment: Qt.AlignVCenter
                                        Layout.maximumWidth: 100 * guiApp.scaleFactor
                                        text: itemData.additionalInfo || ""
                                        font: mainFont.dapFont.regular13
                                        color: currTheme.gray
                                        verticalAlignment: Text.AlignVCenter
                                        horizontalAlignment: Text.AlignLeft

                                        elide: Text.ElideRight
                                        visible: text !== ""
                                    }

                                    // Copy button per line
                                    Image
                                    {
                                        id: miltyCopyButton
                                        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                                        Layout.maximumWidth: 16 * guiApp.scaleFactor
                                        Layout.maximumHeight: 16 * guiApp.scaleFactor
                                        Layout.minimumWidth: 16 * guiApp.scaleFactor
                                        Layout.minimumHeight: 16 * guiApp.scaleFactor

                                        mipmap: true
                                        visible: itemData.copyButton === true
                                        source: multyImgArea.containsMouse ? pathResources + pathTheme + "/icons/other/copy_hover_small.svg":
                                                                             pathResources + pathTheme + "/icons/other/copy_small.svg"

                                        MouseArea
                                        {
                                            id: multyImgArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked:
                                            {
                                                showInfoNotification("Copied", "check_icon.png")
                                                clipboard.setText((modelData === null || modelData === undefined) ? "" : String(modelData))
                                            }
                                        }
                                    }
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
