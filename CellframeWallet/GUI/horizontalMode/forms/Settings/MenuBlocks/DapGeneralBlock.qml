import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt.labs.settings 1.0
import "../../controls"
import "qrc:/widgets"

import "qrc:/horizontalMode/forms"

ColumnLayout
{
    id:control
    anchors.fill: parent

    spacing: 0

    ListModel{
        id: langModel
        ListElement{name:"English"}
        ListElement{name:"Chinese"}
        ListElement{name:"Czech"}
        ListElement{name:"Dutch"}
        ListElement{name:"Portuguese"}
    }
    ListModel{
        id: themeModel
        ListElement{name:"Dark Theme"}
        ListElement{name:"White Theme"}
    }

    ListModel{
        id: selectModeModel
        ListElement{name:"Local"}
        ListElement{name:"Remote"}
    }

    Item
    {
        Layout.fillWidth: true
        height: guiApp.scale(42)

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("General settings")
        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        height: guiApp.scale(30)
        color: currTheme.mainBackground

        visible: false

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Language")
        }
    }

    Item {
        height: guiApp.scale(60)
        Layout.fillWidth: true

        visible: false

        DapCustomComboBox
        {
            id: comboBoxCurrentLanguage

            model: langModel

            anchors.centerIn: parent
            anchors.fill: parent
            anchors.margins: guiApp.scale(10)
            anchors.bottomMargin: 0
            anchors.topMargin: guiApp.scale(5)
            anchors.leftMargin: guiApp.scale(10)
            backgroundColorShow: currTheme.secondaryBackground

            font: mainFont.dapFont.regular16

            defaultText: qsTr("Language")

        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        Layout.topMargin: guiApp.scale(8)
//        Layout.bottomMargin: 1
        height: guiApp.scale(30)
        color: currTheme.mainBackground

        visible: false

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Theme")
        }
    }
    ButtonGroup
    {
        id: buttonGroup
    }


    ListView{
        id: themeView
        visible: false
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: contentHeight
        clip: true

        model: themeModel

        delegate:
        Item {
            width: themeView.width
            height: guiApp.scale(50)
            onHeightChanged: themeView.contentHeight = height

            RowLayout
            {
                anchors.fill: parent

                Text
                {
                    Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                    Layout.leftMargin: guiApp.scale(24)

                    font: mainFont.dapFont.regular16
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: name
                }

                DapRadioButton
                {
                    id: radioBut

                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    Layout.preferredHeight: guiApp.scale(46)
                    Layout.preferredWidth: guiApp.scale(46)
                    Layout.rightMargin: guiApp.scale(11)

                    ButtonGroup.group: buttonGroup

                    indicatorInnerSize: guiApp.scale(46)
                    implicitHeight: indicatorInnerSize
                    nameRadioButton: ""

                    checked: name === "Dark Theme"
                }
            }
            Rectangle
            {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: currTheme.mainBackground
            }

            MouseArea{
                anchors.fill: parent
                onClicked: radioBut.checked = true
            }
        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        height: guiApp.scale(30)
        color: currTheme.mainBackground

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Node connect mode")
        }
    }

    //--------------custom switch---------------------//
    Rectangle{
        property int selectedItem: app.getNodeMode()

        id: customModeSwitch
        Layout.fillWidth: true
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        Layout.bottomMargin: guiApp.scale(16)
        Layout.topMargin: guiApp.scale(12)
        height: guiApp.scale(32)

        border.color: currTheme.input
        color: currTheme.mainBackground
        radius: height * 0.5

        Rectangle
        {
            id: firstItem
            x: guiApp.scale(4)
            anchors.verticalCenter: parent.verticalCenter
            z: 1
            color: parent.selectedItem ? "transparent"
                                       : currTheme.mainButtonColorNormal1
            radius: height * 0.5
            width: parent.width / 2
            height: parent.height - guiApp.scale(8)

            Text
            {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                height: firstItem.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: currTheme.white
                font: mainFont.dapFont.medium14
                text: qsTr("Local")
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    customModeSwitch.selectedItem = 0
                    customModeSwitch.clickSwitchMode()
                }
            }
        }

        Rectangle
        {
            id: secondItem
            x: guiApp.scale(4) + firstItem.width
            anchors.verticalCenter: parent.verticalCenter
            z: 1
            color: !parent.selectedItem ? "transparent"
                                        : currTheme.mainButtonColorNormal0
            radius: height * 0.5
            width: parent.width / 2 - guiApp.scale(8)
            height: parent.height - guiApp.scale(8)

            Text
            {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                height: secondItem.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: currTheme.white
                font: mainFont.dapFont.medium14
                text: qsTr("Remote")
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    customModeSwitch.selectedItem = 1
                    customModeSwitch.clickSwitchMode()
                }
            }
        }

        function clickSwitchMode()
        {
            if(app.getNodeMode() !== customModeSwitch.selectedItem)
            {
                app.setNodeMode(customModeSwitch.selectedItem)
                // Qt.exit(RESTART_CODE)
            }
        }
    }
    //--------------custom switch---------------------//

    Rectangle
    {
        visible: app.getNodeMode()
        Layout.fillWidth: true
        height: 30
        color: currTheme.mainBackground

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("RPC node address")
        }
    }

    Item
    {
        visible: app.getNodeMode()
        height: guiApp.scale(70)
        Layout.fillWidth: true

        DapTextField
        {
            id: inputRpcAddress
            anchors.fill: parent
            anchors.margins: guiApp.scale(16)
            placeholderText: "<ip_address:port> or <domain_name>"
            text: app.getRPCAddress()
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignLeft
            borderWidth: guiApp.scale(1)
            borderRadius: guiApp.scale(4)
            selectByMouse: true

            onTextChanged: {
                setAddress.enabled = app.getRPCAddress() !== inputRpcAddress.text
            }

            DapContextMenu{}
        }
    }

    RowLayout
    {
        Layout.fillWidth: true
        Layout.margins: guiApp.scale(16)
        Layout.topMargin: 0
        height: guiApp.scale(40)
        visible: app.getNodeMode()
        spacing: guiApp.scale(16)

        DapButton
        {
            id: setAddress

            focus: false

            Layout.fillWidth: true

            Layout.minimumHeight: guiApp.scale(26)
            Layout.maximumHeight: guiApp.scale(26)

//            Layout.leftMargin: 16
//            Layout.rightMargin: 16
//            Layout.topMargin: 10
//            Layout.bottomMargin: 20
            enabled: app.getRPCAddress() !== inputRpcAddress.text

            textButton: qsTr("Set")

            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:
            {
                app.setRPCAddress(inputRpcAddress.text)
                resetAddress.enabled = app.getRPCAddress() !== "rpc.cellframe.net"
                enabled = app.getRPCAddress() !== inputRpcAddress.text

                dapMainWindow.infoItem.showInfo(
                                            guiApp.scale(235), 0,
                                            dapMainWindow.width * 0.5,
                                            guiApp.scale(8),
                                            qsTr("Address setting successful"),
                                            "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")

//                Qt.exit(RESTART_CODE)
            }
        }

        DapButton
        {
            id: resetAddress

            focus: false

            Layout.fillWidth: true

            Layout.minimumHeight: guiApp.scale(26)
            Layout.maximumHeight: guiApp.scale(26)

            enabled: app.getRPCAddress() !== "rpc.cellframe.net"

            textButton: qsTr("Reset")

            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked: {
                app.resetRPCAddress()
                inputRpcAddress.text = app.getRPCAddress()
                resetAddress.enabled = app.getRPCAddress() !== "rpc.cellframe.net"

                dapMainWindow.infoItem.showInfo(
                                            guiApp.scale(230), 0,
                                            dapMainWindow.width * 0.5,
                                            guiApp.scale(8),
                                            qsTr("Address reset successful"),
                                            "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")

//                Qt.exit(RESTART_CODE)
            }
        }
    }

    Rectangle
    {
        visible: !app.getNodeMode()
        Layout.fillWidth: true
        height: guiApp.scale(30)
        color: currTheme.mainBackground

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Node service")
        }
    }

    Item
    {
        visible: !app.getNodeMode()
        height: guiApp.scale(60)
        Layout.fillWidth: true
        RowLayout
        {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: guiApp.scale(16)
            anchors.rightMargin: guiApp.scale(16)

            Text
            {
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                Layout.fillWidth: true
                Layout.fillHeight: true

                font: mainFont.dapFont.regular14
                color: currTheme.white
                verticalAlignment: Qt.AlignVCenter
                 text: qsTr("Node service enable")
            }
            DapSwitch
            {
                id: switchTab
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                Layout.preferredHeight: guiApp.scale(26)
                Layout.preferredWidth: guiApp.scale(46)

                indicatorSize: guiApp.scale(30)

                backgroundColor: currTheme.mainBackground
                borderColor: currTheme.reflectionLight
                shadowColor: currTheme.shadowColor

                checked: cellframeNodeWrapper.nodeServiceLoaded

                function toggle() {
                    if(cellframeNodeWrapper.nodeServiceLoaded)
                        cellframeNodeWrapper.disableNodeService()
                    else
                        cellframeNodeWrapper.enableNodeService()
                }

                Connections
                {
                    target: cellframeNodeWrapper
                    function onSignalServiceLoadedChange()
                    {
                        if(switchTab.checked !== cellframeNodeWrapper.nodeServiceLoaded)
                        {
                            switchTab.checked = cellframeNodeWrapper.nodeServiceLoaded

                            if (switchTab.state === "on" && !switchTab.checked)
                            {
                                switchTab.state = "off"
                            }
                            else if(switchTab.state === "off" && switchTab.checked)
                            {
                                switchTab.state = "on"
                            }
                        }
                    }
                }
            }
        }
    }

    DapButton
    {
        id: startStopNode

        focus: false

        Layout.fillWidth: true

        Layout.minimumHeight: guiApp.scale(26)
        Layout.maximumHeight: guiApp.scale(26)

        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        Layout.topMargin: guiApp.scale(10)
        Layout.bottomMargin: guiApp.scale(20)

        visible: !app.getNodeMode() ? switchTab.checked && (CURRENT_OS !== "macos") : false

        textButton:
        {
            if(app.getNodeMode() === 0)
                return cellframeNodeWrapper.nodeRunning ? qsTr("Stop Node") : qsTr("Start Node")
            return ""
        }

        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onClicked: {
            if(cellframeNodeWrapper.nodeRunning)
                cellframeNodeWrapper.stopNode()
            else
                cellframeNodeWrapper.startNode()
        }
    }

    Rectangle
    {
        Layout.fillWidth: true
        height: guiApp.scale(30)
        color: currTheme.mainBackground
        visible: false

        Text
        {
            anchors.fill: parent
            anchors.leftMargin: guiApp.scale(16)
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.medium12
            color: currTheme.white
            verticalAlignment: Qt.AlignVCenter
            text: qsTr("Skin")
        }
    }

    Connections
    {
        target: settingsModule

        function onResultNodeRequest(messaage)
        {
            dapMainWindow.infoItem.showInfo(
                        guiApp.scale(200),0,
                        dapMainWindow.width*0.5,
                        guiApp.scale(8),
                        messaage,
                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")
        }

        function errorNodeRequest(messaage)
        {
            dapMainWindow.infoItem.showInfo(
                        guiApp.scale(200),0,
                        dapMainWindow.width*0.5,
                        guiApp.scale(8),
                        messaage,
                        "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/no_icon.png")
        }
    }
}
