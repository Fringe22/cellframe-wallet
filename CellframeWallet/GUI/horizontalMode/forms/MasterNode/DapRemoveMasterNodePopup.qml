import QtQuick 2.4
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"
import "../controls"

Item
{
    property var removeModel: ({"nodeAddress" : "", "network": ""})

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
        id: frameRemoveDialog
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 400 * guiApp.scaleFactor
        height: 380 * guiApp.scaleFactor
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
            width: parent.width - 80 * guiApp.scaleFactor
            height: 50 * guiApp.scaleFactor
            anchors.leftMargin: 40 * guiApp.scaleFactor
            anchors.rightMargin: 40 * guiApp.scaleFactor
            anchors.topMargin: 24 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            Text
            {
                width: parent.width
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Are you sure you would like to delete this master node?")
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

            // Warning text about data backup
            Item
            {
                Layout.fillWidth: true
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                height: 70 * guiApp.scaleFactor

                Rectangle
                {
                    anchors.fill: parent
                    color: currTheme.red
                    radius: 8 * guiApp.scaleFactor
                    opacity: 0.1
                }

                Text
                {
                    anchors.fill: parent
                    anchors.margins: 12 * guiApp.scaleFactor
                    text: qsTr("⚠️ Warning: Before deleting the master node, it is recommended to save all data about it for potential future recovery.")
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
                height: 40 * guiApp.scaleFactor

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
                            text: removeModel.network || ""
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
                            text: removeModel.nodeAddress || ""
                            color: currTheme.white
                            font: mainFont.dapFont.medium12
                            Layout.fillWidth: true
                        }
                    }
                }
            }

            RowLayout
            {
                Layout.fillWidth: true
                height: 60 * guiApp.scaleFactor
                Layout.topMargin: 3 * guiApp.scaleFactor
                Layout.leftMargin: 24 * guiApp.scaleFactor
                Layout.rightMargin: 24 * guiApp.scaleFactor
                spacing: 6 * guiApp.scaleFactor

                Image {
                    id: checkBox
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    sourceSize.width: 46 * guiApp.scaleFactor
                    sourceSize.height: 46 * guiApp.scaleFactor
                    property bool isChecked: false
                    source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png" : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"
                    MouseArea {
                        anchors.fill: parent
                        onClicked: checkBox.isChecked = !checkBox.isChecked
                    }
                }

                Text {
                    id: warningText
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    font: mainFont.dapFont.regular12
                    color: currTheme.white
                    text: qsTr("I am sure that I want to delete this master node")
                    wrapMode: Text.WordWrap

                    MouseArea {
                        anchors.fill: parent
                        onClicked: checkBox.isChecked = !checkBox.isChecked
                    }
                }
            }
        }

        Item
        {
            id: buttonFrame
            width: parent.width - 48 * guiApp.scaleFactor
            height: 36 * guiApp.scaleFactor
            anchors.leftMargin: 24 * guiApp.scaleFactor
            anchors.rightMargin: 24 * guiApp.scaleFactor
            anchors.bottomMargin: 24 * guiApp.scaleFactor
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter

            DapButton
            {
                width: parent.width
                height: parent.height
                textButton: qsTr("Delete Master Node")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.regular14
                enabled: checkBox.isChecked
                onClicked:
                {
                    console.log("Deleting master node: " + (removeModel.network || "unknown"))
                    nodeMasterModule.cencelRegistration()
                    hide()
                }
            }
        }
    }

    InnerShadow
    {
        anchors.fill: frameRemoveDialog
        source: frameRemoveDialog
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: frameRemoveDialog.opacity
        fast: true
        cached: true
    }

    DropShadow
    {
        anchors.fill: frameRemoveDialog
        source: frameRemoveDialog
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: frameRemoveDialog.opacity ? 0.42 : 0
        cached: true
    }

    function hide()
    {
        backgroundFrame.opacity = 0.0
        frameRemoveDialog.opacity = 0.0
        visible = false
    }

    function show(model)
    {
        checkBox.isChecked = false
        visible = true

        removeModel = model

        backgroundFrame.opacity = 0.4
        frameRemoveDialog.opacity = 1
    }
} 
