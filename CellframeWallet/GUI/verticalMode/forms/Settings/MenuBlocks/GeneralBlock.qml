import QtQuick 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt.labs.settings 1.0
import "../../controls"
import "qrc:/widgets"
import "../"
import "../BottomForms"


ColumnLayout
{
    anchors.fill: parent
    property bool sendRequest: false
    property bool isDeactivate: false
    property string popupMode: ""
    property real newScale: 1.0

    ListModel
    {
        id: modelLanguages
        ListElement { tag: "en"
            name: "English"}
        ListElement { tag: "zh"
            name: "Chinese"}
        ListElement { tag: "cs"
            name: "Czech"}
        ListElement { tag: "nl"
            name: "Dutch"}
        ListElement { tag: "pt"
            name: "Portuguese"}
        ListElement { tag: "ru"
            name: "Russian"}
    }

    Flickable{
        id: flickElement
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: mainLay.implicitHeight + walletView.contentHeight
        interactive: true
        clip: true

        MouseArea{
            anchors.fill: parent
            onClicked: {
                comboBoxCurrentNetwork.popupVisible = false
                comboBoxCurrentNetwork.popup.visible = false
            }
        }

        ColumnLayout
        {
            id: mainLay
            anchors.fill: parent
            spacing: 10 * guiApp.scaleFactor

            // TEMPORARY HIDE
            // Until dictionary will not filled
            /*
            HeaderSection{
                Layout.fillWidth: true
                height: 30
                text: qsTr("GUI language")
            }

            DefaultComboBox
            {
                id: comboBoxLanguage

                z: popupVisible ? 100 : 0

                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.rightMargin: 16

                property bool init: false

                model: modelLanguages

                font: mainFont.dapFont.regular14

                backgroundColor: popupVisible? currTheme.secondaryBackground : "transparent"
                indicatorSource: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/new/icon_chevronDownNormal.svg"

                Component.onCompleted:
                {
                    init = true

                    console.log("comboBoxLanguage onCompleted",
                                logicMainApp.currentLanguageIndex)
                    setCurrentIndex(logicMainApp.currentLanguageIndex)
                }

                onCurrentIndexChanged:
                {
                    if (init)
                    {
                        console.log("comboBoxLanguage",
                                    currentIndex,
                                    modelLanguages.get(currentIndex).tag)

                        translator.setLanguage(modelLanguages.get(currentIndex).tag)

                        logicMainApp.currentLanguageIndex = currentIndex
                        logicMainApp.currentLanguageName =
                                modelLanguages.get(currentIndex).tag

                        console.log("logicMainApp.currentLanguageIndex",
                                    logicMainApp.currentLanguageIndex)
                    }
                }
            }*/

            HeaderSection
            {
                visible: CURRENT_OS !== "android"

                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor
                text: qsTr("Node connect mode")
            }

            DapSelectorSwitch
            {
                property int selectedItem: app.getNodeMode()

                visible: CURRENT_OS !== "android"

                id: nodeSwitch
                Layout.leftMargin: 16 * guiApp.scaleFactor
                height: 35 * guiApp.scaleFactor
                firstName: qsTr("Local")
                secondName: qsTr("Remote")
                firstColor: currTheme.green
                secondColor: currTheme.red
                itemHorisontalBorder: 16 * guiApp.scaleFactor

                onToggled:
                {
                    if (selectedItem)
                    {
                        nodeSwitch.selectedItem = 0
                        nodeSwitch.clickSwitchMode()
                    }
                    else
                    {
                        nodeSwitch.selectedItem = 1
                        nodeSwitch.clickSwitchMode()
                    }
                }

                Component.onCompleted:
                {
                    if(!selectedItem)
                    {
                        nodeSwitch.setSelected("first")
                    }
                    else
                    {
                        nodeSwitch.setSelected("second")
                    }
                }

                function clickSwitchMode()
                {
                    if(app.getNodeMode() !== nodeSwitch.selectedItem)
                    {
                        app.setNodeMode(nodeSwitch.selectedItem)
                    }
                }
            }

            HeaderSection{
                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor
                text: qsTr("Choose a wallet")
            }

            ButtonGroup
            {
                id: buttonGroup
            }

            ListView {
                id: walletView
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor

                model: walletModelList
                interactive: false
                clip: true
                spacing: 0

                Behavior on Layout.preferredHeight {
                    NumberAnimation{duration: 200}
                }

                delegate:
                RowLayout
                {
                    id: rowWallets
                    width: walletView.width
                    height: 64 * guiApp.scaleFactor

                    Item
                    {
                        id: block
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        MouseArea
                        {
                            anchors.fill: parent
                            onClicked:
                            {
                                radioBut.clicked();
                                comboBoxCurrentNetwork.popupVisible = false
                                comboBoxCurrentNetwork.popup.visible = false
                            }
                        }

                        Item
                        {
                            width: 250 * guiApp.scaleFactor
                            height: 16 * guiApp.scaleFactor
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.topMargin: 10 * guiApp.scaleFactor
                            anchors.leftMargin:14 * guiApp.scaleFactor

                            DapBigText
                            {
                                id: nameText
                                anchors.fill: parent
                                textFont: mainFont.dapFont.regular13
                                fullText: walletName
                            }
                        }

                        Item
                        {
                            id: rowLay
                            width: 107 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.topMargin: 34 * guiApp.scaleFactor
                            anchors.leftMargin: 14 * guiApp.scaleFactor
                            visible: statusProtected === "Active" || statusProtected === ""

                            DapText
                            {
                                id: textMetworkAddress
                                width: 77 * guiApp.scaleFactor
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter

                                fontDapText: mainFont.dapFont.regular14
                                color: currTheme.gray
                                fullText: ""

                                textElide: Text.ElideMiddle
                                horizontalAlignment: Qt.AlignJustify

                                Component.onCompleted: updateAddress()

                                Connections
                                {
                                    target: walletModule
                                    function onCurrentNetworkChanged()
                                    {
                                        textMetworkAddress.updateAddress()
                                    }
                                }

                                function updateAddress()
                                {
                                    var addr = ""
                                    if(rowLay.visible) addr = walletModule.getAddressWallet(walletModule.currentNetworkName, walletName)
                                    textMetworkAddress.fullText = addr
                                    textMetworkAddress.checkTextElide()
                                    textMetworkAddress.updateText()
                                }
                            }

                            CopyButton
                            {
                                id: networkAddressCopyButton
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                popupText: qsTr("Address copied")
                                onCopyClicked:
                                    textMetworkAddress.copyFullText()
                            }
                        }

                        DapToolTipInfo
                        {
                            id: activeStatus
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 45 * guiApp.scaleFactor
                            visible: model.statusProtected !== ""
                            text.wrapMode: Text.NoWrap

                            sourceSize: Qt.size(24 * guiApp.scaleFactor,24 * guiApp.scaleFactor)

                            toolTip.width: text.implicitWidth + 16 * guiApp.scaleFactor
                            toolTip.x: -toolTip.width/2 + 8 * guiApp.scaleFactor
                            scaleFactor: guiApp.scaleFactor

                            contentText: model.statusProtected === "Active" ? qsTr("Deactivate wallet") : qsTr("Activate wallet")

                            indicatorSrcNormal: model.statusProtected === "Active" ? "qrc:/verticalMode/Resources/BlackTheme/icons/other/icon_activate.svg":
                                                                                     "qrc:/verticalMode/Resources/BlackTheme/icons/other/icon_deactivate.svg"
                            indicatorSrcHover: model.statusProtected === "Active" ? "qrc:/verticalMode/Resources/BlackTheme/icons/other/icon_activateHover.svg":
                                                                                    "qrc:/verticalMode/Resources/BlackTheme/icons/other/icon_deactivateHover.svg"



                            onClicked:
                            {
                                comboBoxCurrentNetwork.popupVisible = false
                                comboBoxCurrentNetwork.popup.visible = false

                                model.statusProtected === "Active" ? dapBottomPopup.showDeactivateWallet(walletName):
                                                                     dapBottomPopup.showActivateWallet(walletName, false)

                                isDeactivate = model.statusProtected !== "Active"
                            }

                            Connections
                            {
                                target: dapBottomPopup

                                function onActivatingSignal(nameWallet, statusRequest){
                                    if(nameWallet === walletName && statusRequest)
                                    {
                                        walletModule.setCurrentWallet(walletName)
                                        activeStatus.mouseArea.enabled = false
                                    }
                                }

                                function onDeactivatingSignal(nameWallet, statusRequest){
                                    if(nameWallet === walletName && statusRequest)
                                    {
                                        activeStatus.mouseArea.enabled = false
                                    }
                                }
                            }
                        }

                        Item
                        {
                            width: 20 * guiApp.scaleFactor
                            height: 20 * guiApp.scaleFactor
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: 14 * guiApp.scaleFactor

                            DapRadioButton
                            {
                                id: radioBut
                                width: 46 * guiApp.scaleFactor
                                height: 46 * guiApp.scaleFactor
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.horizontalCenter: parent.horizontalCenter

                                ButtonGroup.group: buttonGroup

                                nameRadioButton: qsTr("")
                                indicatorInnerSize: 46 * guiApp.scaleFactor
                                spaceIndicatorText: 3 * guiApp.scaleFactor
                                fontRadioButton: mainFont.dapFont.regular16
                                implicitHeight: indicatorInnerSize
                                checked: walletName === walletModule.currentWalletName ? true : false

                                onClicked:
                                {
                                    comboBoxCurrentNetwork.popupVisible = false
                                    comboBoxCurrentNetwork.popup.visible = false
                                    if(walletModule.currentWalletName !== walletName) walletModule.setCurrentWallet(walletName)
                                }
                            }
                        }


                        Rectangle
                        {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: currTheme.secondaryBackground
                        }
                    }
                }
            }


            HeaderSection{
                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor
                text: qsTr("Networks")
            }

            Item {
                Layout.topMargin: -17 * guiApp.scaleFactor
                height: 60 * guiApp.scaleFactor
                Layout.fillWidth: true
                z: 1

                DefaultComboBox
                {
                    id: comboBoxCurrentNetwork

                    property bool isInit: false

                    model: netListModelLight
                    mainTextRole: "name"

                    anchors.fill: parent
                    anchors.bottomMargin: 0
                    anchors.topMargin: 5 * guiApp.scaleFactor
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor

                    font: mainFont.dapFont.regular14

                    backgroundColor: popupVisible? currTheme.secondaryBackground : "transparent"
                    indicatorSource: "qrc:/verticalMode/Resources/" + pathTheme + "/icons/new/icon_chevronDownNormal.svg"

                    defaultText: qsTr("Networks")

                    Component.onCompleted:
                    {
                        isInit = true
                        for(var i=0; i<model.count; ++i)
                        {
                            if(model.get(i).name === walletModule.currentNetworkName)
                            {
                                setCurrentIndex(i)
                                break
                            }
                        }
                    }

                    onCurrentIndexChanged:
                    {
                        if(isInit)
                        {
                            if(walletModule.currentNetworkName !== displayText)
                            {
                                walletModule.currentNetworkName = displayText
                            }
                        }
                        dapMainWindow.changeCurrentNetwork()
                    }
                }
            }

            HeaderSection{
                Layout.topMargin: 10 * guiApp.scaleFactor
                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor
                text: qsTr("Orientation")
                visible: CURRENT_OS !== "android"
            }

            RowLayout
            {
                property bool isVertical: guiApp.guiMode = "vertical"
                id: orientationLayout
                Layout.topMargin: 20 * guiApp.scaleFactor
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.bottomMargin: 10 * guiApp.scaleFactor
                spacing: 15 * guiApp.scaleFactor
                visible: CURRENT_OS !== "android"

                DapButton
                {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 26 * guiApp.scaleFactor
                    Layout.maximumHeight: 26 * guiApp.scaleFactor

                    focus: false
                    selected: !orientationLayout.isVertical
                    textButton: qsTr("Horizontal")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked:
                    {
                        if(!selected)
                        {
                            orientationLayout.isVertical = !orientationLayout.isVertical
                            guiApp.guiMode = "horizontal"
                        }
                    }
                }

                DapButton
                {
                    Layout.fillWidth: true
                    Layout.minimumHeight: 26 * guiApp.scaleFactor
                    Layout.maximumHeight: 26 * guiApp.scaleFactor

                    focus: false
                    selected: orientationLayout.isVertical
                    textButton: qsTr("Vertical")
                    fontButton: mainFont.dapFont.medium14
                    horizontalAligmentText: Text.AlignHCenter

                    onClicked:
                    {
                        if(!selected)
                        {
                            orientationLayout.isVertical = !orientationLayout.isVertical
                            guiApp.guiMode = "vertical"
                        }
                    }
                }
            }

            ColumnLayout
            {
                Layout.fillWidth: true
                Layout.topMargin: 10 * guiApp.scaleFactor
                visible: !params.isMobile

                HeaderSection{
                    Layout.fillWidth: true
                    height: 30 * guiApp.scaleFactor
                    text: qsTr("Window scale")
                }

                Item{
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor
//                    Layout.topMargin: -17
                    height: 50 * guiApp.scaleFactor

                    RowLayout
                    {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor

                        Text {
                            Layout.alignment: Qt.AlignLeft
                            horizontalAlignment: Text.AlignLeft
                            verticalAlignment: Text.AlignVCenter

                            text: qsTr("Scale value")
                            font: mainFont.dapFont.regular14
                            color: currTheme.white
                        }

                        DapDoubleSpinBox
                        {
                            id: scaleSpinbox

                            Layout.alignment: Qt.AlignRight
                            Layout.maximumWidth: 94 * guiApp.scaleFactor
                            Layout.minimumWidth: 94 * guiApp.scaleFactor

                            Layout.minimumHeight: 18 * guiApp.scaleFactor
                            Layout.maximumHeight: 18 * guiApp.scaleFactor

                            font: mainFont.dapFont.regular14

                            realFrom: params.minScale
                            realTo: params.maxScale
                            realStep: 0.05
                            decimals: 2

                            maxSym: 4

                            value: Math.round(params.settingsScale*100)
                        }
                    }

                }

                DapMessagePopup
                {
                    id: popup
                    dapButtonCancel.visible: true
                    dapButtonOk.textButton: qsTr("Accept")

                    onSignalAccept:
                    {
                        if (popupMode === "scale")
                        {
                            if (accept)
                                params.setNewScale(newScale)
                        }
                    }
                    onOpened:
                    {
                        dapMainWindow.blurBackground = true
                    }
                    onClosed:
                    {
                        dapMainWindow.blurBackground = false
                    }
                }

                Item {
                    height: 26 * guiApp.scaleFactor
                    Layout.fillWidth: true
    //                Layout.topMargin: 20
//                    Layout.topMargin: -17
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    RowLayout
                    {
                        anchors.fill: parent
                        spacing: 10 * guiApp.scaleFactor

                        DapButton
                        {
                            id: resetScale

                            focus: false

                            Layout.fillWidth: true

                            Layout.minimumHeight: 26 * guiApp.scaleFactor
                            Layout.maximumHeight: 26 * guiApp.scaleFactor

                            textButton: qsTr("Reset scale")

                            fontButton: mainFont.dapFont.medium14
                            horizontalAligmentText: Text.AlignHCenter

                            onClicked:
                            {
                                newScale = 1.0

                                popupMode = "scale"

                                popup.smartOpen(qsTr("Confirm reboot"),
                                    qsTr("You must restart the application to apply the new scale. Do you want to restart now?"))
                            }
                        }

                        DapButton
                        {
                            id: applyScale

                            focus: false

                            Layout.fillWidth: true

                            Layout.minimumHeight: 26 * guiApp.scaleFactor
                            Layout.maximumHeight: 26 * guiApp.scaleFactor

                            textButton: qsTr("Apply scale")

                            fontButton: mainFont.dapFont.medium14
                            horizontalAligmentText: Text.AlignHCenter

                            onClicked:
                            {
                                if (scaleSpinbox.editedValue != scaleSpinbox.realValue)
                                {
                                    console.log("scaleSpinbox.editedValue",
                                                scaleSpinbox.editedValue,
                                                "scaleSpinbox.realValue",
                                                scaleSpinbox.realValue)

                                    newScale = scaleSpinbox.editedValue
                                }
                                else
                                    newScale = scaleSpinbox.realValue

                                console.log("newScale", newScale)

                                popupMode = "scale"

                                popup.smartOpen(qsTr("Confirm reboot"),
                                    qsTr("You must restart the application to apply the new scale. Do you want to restart now?"))
                            }
                        }
                    }
                }
            }

            HeaderSection
            {
                Layout.fillWidth: true
                height: 30 * guiApp.scaleFactor
                text: qsTr("Info")
                z: 0
            }

            Item
            {
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.topMargin: -17 * guiApp.scaleFactor
                height: 50 * guiApp.scaleFactor
                z: 0

                RowLayout
                {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor

                    Text {
                        Layout.alignment: Qt.AlignLeft
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter

                        text: qsTr( "Wallet version ") + settingsModule.walletVersion
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                    }

                    Item{Layout.fillWidth: true}

                    Text {
                        Layout.alignment: Qt.AlignRight
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter

                        text: qsTr("Check update")
                        font: mainFont.dapFont.medium14
                        color: currTheme.lime

                        MouseArea{
                            anchors.fill: parent
                            onClicked:
                            {
                                comboBoxCurrentNetwork.popupVisible = false
                                comboBoxCurrentNetwork.popup.visible = false

                                sendRequest = true
                                logicMainApp.requestToService("DapVersionController", "version")
                            }
                        }
                    }
                }

                Rectangle
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: currTheme.secondaryBackground
                }
            }

            Item
            {
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.topMargin: -17 * guiApp.scaleFactor
                height: 50 * guiApp.scaleFactor
                z: 0

                Text
                {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor

                    Layout.alignment: Qt.AlignLeft
                    horizontalAlignment: Text.AlignLeft
                    verticalAlignment: Text.AlignVCenter

                    text: qsTr( "Node version ") + settingsModule.nodeVersion
                    font: mainFont.dapFont.regular14
                    color: currTheme.white
                }

                Rectangle
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: currTheme.secondaryBackground
                }
            }

            Item{
                visible: !params.isMobile
                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.topMargin: -17 * guiApp.scaleFactor
                height: 50 * guiApp.scaleFactor
                z: 0

                RowLayout
                {
                    anchors.fill: parent
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.rightMargin: 16 * guiApp.scaleFactor
                    spacing: 5 * guiApp.scaleFactor

                    Text
                    {
                        Layout.alignment: Qt.AlignLeft
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter

                        text: qsTr( "Node connection status ")
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                    }

                    Item{Layout.fillWidth: true}

                    DapImageLoader
                    {
                        id: notifyState
                        Layout.preferredHeight: 8 * guiApp.scaleFactor
                        Layout.preferredWidth: 8 * guiApp.scaleFactor
                        innerWidth: 8 * guiApp.scaleFactor
                        innerHeight: 8 * guiApp.scaleFactor
                        source: dapNotifyController.isConnected ? "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_online.png":
                                                          "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/indicator_error.png"
                    }

                    Text
                    {
                        Layout.alignment: Qt.AlignRight
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter
                        text: dapNotifyController.isConnected ? qsTr("Online") : qsTr("Offline")
                        font: mainFont.dapFont.regular14
                        color: dapNotifyController.isConnected ? currTheme.green : currTheme.red
                    }
                }

                Rectangle
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: currTheme.secondaryBackground
                }
            }
            Item
            {
                visible: !params.isMobile

                Layout.fillWidth: true
                Layout.leftMargin: 16 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                Layout.topMargin: -17 * guiApp.scaleFactor
                height: !modulesController.FULL_SCREEN_USE ? 50 * guiApp.scaleFactor : 0
                z: 0

                RowLayout
                {
                    anchors.fill: parent
                    spacing: 10 * guiApp.scaleFactor

                    DapButton
                    {
                        Layout.fillWidth: true


                        Layout.minimumHeight: 26 * guiApp.scaleFactor
                        Layout.maximumHeight: 26 * guiApp.scaleFactor
                        hoverEnabled: true

                        textButton: qsTr("Full screen")

                        implicitHeight: 26 * guiApp.scaleFactor
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter

                        onClicked:
                        {
                            fullScreen.onClickFullScreen()
                        }
                    }

                    DapButton
                    {
                        Layout.fillWidth: true

                        Layout.minimumHeight: 26 * guiApp.scaleFactor
                        Layout.maximumHeight: 26 * guiApp.scaleFactor
                        hoverEnabled: true

                        textButton: qsTr("Close")

                        implicitHeight: 26 * guiApp.scaleFactor
                        fontButton: mainFont.dapFont.medium14
                        horizontalAligmentText: Text.AlignHCenter

                        onClicked:
                        {
                            fullScreen.onClose()
                        }
                    }
                }

                Rectangle
                {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: currTheme.secondaryBackground
                }
            }
        }
    }

    Item
    {
        Layout.fillWidth: true
        height: 108 * guiApp.scaleFactor

        MouseArea
        {
            anchors.fill: parent
            onClicked: {
                comboBoxCurrentNetwork.popupVisible = false
                comboBoxCurrentNetwork.popup.visible = false
            }
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.leftMargin: 81 * guiApp.scaleFactor
            anchors.rightMargin: 81 * guiApp.scaleFactor
            anchors.topMargin: 12 * guiApp.scaleFactor
            anchors.bottomMargin: 12 * guiApp.scaleFactor
            spacing: 12 * guiApp.scaleFactor

            DapButton
            {
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor
                hoverEnabled: true

                textButton: qsTr("Create a new wallet")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    comboBoxCurrentNetwork.popupVisible = false
                    comboBoxCurrentNetwork.popup.visible = false
                    logicMainApp.restoreWalletMode = false
                    dapBottomPopup.show("qrc:/verticalMode/forms/Settings/BottomForms/DapCreateWallet.qml")
                }
            }

            DapButton
            {
                Layout.fillWidth: true

                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor
                hoverEnabled: true

                textButton: qsTr("Import an existing wallet")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:
                {
                    comboBoxCurrentNetwork.popupVisible = false
                    comboBoxCurrentNetwork.popup.visible = false
                    logicMainApp.restoreWalletMode = true
                    dapBottomPopup.show("qrc:/verticalMode/forms/Settings/BottomForms/DapCreateWallet.qml")
                }
            }
        }
    }

    onSendRequestChanged: if(sendRequest) timeout.start()

    Timer
    {
        id: timeout
        interval: 10000; running: false; repeat: false;
        onTriggered: {
            messagePopupVersion.smartOpen(qsTr("Wallet update"), qsTr("Service not found"))
            sendRequest = false
        }
    }

    Connections
    {
        target: dapServiceController
        function onWalletCreated()
        {
//            dapIndexCurrentWallet = settingsScreen.dapGeneralBlock.dapContent.dapCurrentWallet
        } 

    }    

    Connections
    {
        target: app

        function onVersionControllerResult(versionResult)
        {
            if(sendRequest)
            {
                timeout.stop()
                var result = versionResult.result
                if(!result.hasUpdate && result.message === "Reply version")
                    logicMainApp.rcvReplyVersion()
                else if(result.message !== "")
                    messagePopupVersion.smartOpen(qsTr("Wallet update"), qsTr("Current version - ") + app.Version +"\n"+
                                                                         qsTr("Last version - ") + versionResult.lastVersion +"\n" +
                                                                         qsTr("Go to website to download?"))
            }
        }
    }

    Connections
    {
        target: messagePopupVersion
        function onClick() {sendRequest = false}
    }
}

