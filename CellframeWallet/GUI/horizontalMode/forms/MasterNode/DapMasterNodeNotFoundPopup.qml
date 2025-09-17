import QtQuick 2.4
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import qmlclipboard
import "qrc:/widgets"
import "../controls"

Item
{
    property var nodeModel: ({})

    QMLClipboard{
        id: clipboard
    }

    Rectangle
    {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity
        color: currTheme.popup
        opacity: 0.0

        MouseArea
        {
            anchors.fill: parent
            hoverEnabled: true
            onClicked: hide()
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle
    {
        id: frameNotFoundDialog
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 400 * guiApp.scaleFactor
        height: 370 * guiApp.scaleFactor
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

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
            onClicked: hide()
        }

        Item
        {
            id: titleBlock
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 24 * guiApp.scaleFactor
            anchors.topMargin: 24 * guiApp.scaleFactor
            height: titleText.contentHeight

            Text
            {
                id: titleText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Master Node Not Found")
                font: mainFont.dapFont.bold14
                lineHeightMode: Text.FixedHeight
                lineHeight: 17.5 * guiApp.scaleFactor
                color: currTheme.white
                wrapMode: Text.WordWrap
            }
        }

        ColumnLayout
        {
            anchors.top: titleBlock.bottom
            anchors.bottom: buttonFrame.top
            anchors.left: parent.left
            anchors.right: parent.right

            // Warning text about node not found
            Item
            {
                Layout.fillWidth: true
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                height: 90 * guiApp.scaleFactor

                Rectangle
                {
                    anchors.fill: parent
                    color: currTheme.orange
                    radius: 8 * guiApp.scaleFactor
                    opacity: 0.1
                }

                Text
                {
                    anchors.fill: parent
                    anchors.margins: 12 * guiApp.scaleFactor
                    text: qsTr("⚠️ Your master node was not found in the list of master nodes. This may indicate that the node is inactive or has been removed from the network.\n\nIf you did not request this action, please contact technical support.")
                    font: mainFont.dapFont.regular12
                    color: currTheme.orange
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                }
            }

            // Node information display
            Item
            {
                Layout.fillWidth: true
                Layout.topMargin: 10 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                height: 90 * guiApp.scaleFactor

                ColumnLayout
                {
                    anchors.fill: parent
                    spacing: 8 * guiApp.scaleFactor

                    RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 8 * guiApp.scaleFactor

                        Text
                        {
                            text: qsTr("Network:")
                            color: currTheme.gray
                            font: mainFont.dapFont.medium12
                            Layout.preferredWidth: 80 * guiApp.scaleFactor
                        }

                        Text
                        {
                            text: nodeModel.network || ""
                            color: currTheme.white
                            font: mainFont.dapFont.medium12
                            Layout.fillWidth: true
                        }
                    }

                    RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 8 * guiApp.scaleFactor

                        Text
                        {
                            text: qsTr("Address:")
                            color: currTheme.gray
                            font: mainFont.dapFont.medium12
                            Layout.preferredWidth: 80 * guiApp.scaleFactor
                        }

                        Text
                        {
                            text: nodeModel.nodeAddress || ""
                            color: currTheme.white
                            font: mainFont.dapFont.medium12
                            Layout.fillWidth: true
                        }
                    }
                    
                    RowLayout
                    {
                        Layout.fillWidth: true
                        spacing: 8 * guiApp.scaleFactor

                        Text
                        {
                            text: qsTr("TX hash:")
                            color: currTheme.gray
                            font: mainFont.dapFont.medium12
                            Layout.preferredWidth: 80 * guiApp.scaleFactor
                        }

                        Text
                        {
                            id: stakeHashText
                            text: nodeModel.stakeHash || ""
                            color: currTheme.white
                            font: mainFont.dapFont.medium12
                            elide: Text.ElideMiddle
                            Layout.fillWidth: true
                        }

                        DapCopyButton
                        {
                            width: 20 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            popupText: qsTr("Value copied")
                            visible: (nodeModel && nodeModel.stakeHash && nodeModel.stakeHash !== "")
                            onCopyClicked: {
                                clipboard.setText(stakeHashText.text)
                            }
                        }
                    }
                }
            }
        }

        Item
        {
            id: buttonFrame
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 24 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            height: 36 * guiApp.scaleFactor

            DapButton
            {
                anchors.fill: parent
                textButton: qsTr("Delete Master Node")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular14
                defaultColorNormal0: currTheme.red
                defaultColorNormal1: currTheme.red
                defaultColorHovered0: currTheme.redHover
                defaultColorHovered1: currTheme.redHover
                onClicked:
                {
                    console.log("Deleting master node: " + (nodeModel.network || "unknown"))
                    nodeMasterModule.cencelRegistration()
                    hide()
                }
            }
        }
    }

    InnerShadow
    {
        anchors.fill: frameNotFoundDialog
        source: frameNotFoundDialog
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: frameNotFoundDialog.opacity
        fast: true
        cached: true
    }

    DropShadow
    {
        anchors.fill: frameNotFoundDialog
        source: frameNotFoundDialog
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: frameNotFoundDialog.opacity ? 0.42 : 0
        cached: true
    }

    function hide()
    {
        backgroundFrame.opacity = 0.0
        frameNotFoundDialog.opacity = 0.0
        visible = false
    }

    function show(model)
    {
        visible = true
        nodeModel = model

        backgroundFrame.opacity = 0.4
        frameNotFoundDialog.opacity = 1
    }
} 
