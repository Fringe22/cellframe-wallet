import QtQuick 2.4
import QtQml
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/widgets"

Item{
    id: popup

    Rectangle {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.mainBackground
        opacity: 0.0

        MouseArea{
            anchors.fill: parent
            hoverEnabled: true
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    ListModel
    {
        id: modeModel
        ListElement
        {
            name: qsTr("Local")
            description: qsTr(": Operate node remotely")
        }
        ListElement
        {
            name: qsTr("Remote")
            description: qsTr(": Operate node locally (may require installation)")
        }
        ListElement
        {
            name: qsTr("Light")
            description: qsTr(": Working with public RPC nodes")
        }
    }

    Rectangle{
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 417 * guiApp.scaleFactor
        height: notWorkTexts.visible ?  app.nodeMode === 1 ? 410 * guiApp.scaleFactor + notWorkTexts.height
                                                           : 322 * guiApp.scaleFactor + notWorkTexts.height
                                     : 316 * guiApp.scaleFactor
        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea{
            anchors.fill: parent
        }

        ColumnLayout {
            id: layout
            anchors.fill: parent
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor
            spacing: 0

            Text{
                Layout.topMargin: 32 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Select Node mode")
                font: mainFont.dapFont.bold17
                color: currTheme.lime
            }

            ListView
            {
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.fillWidth: true
                Layout.preferredHeight: 60 * guiApp.scaleFactor

                model: modeModel

                delegate: RowLayout
                {
                    width: parent.width
                    height: 20 * guiApp.scaleFactor
                    spacing: 0

                    Item{
                        Layout.fillWidth: true
                    }

                    Text{
                        // horizontalAlignment: Text.AlignHCenter
                        Layout.alignment: Qt.AlignHCenter
                        text: name
                        font: mainFont.dapFont.medium14
                        color: currTheme.lime
                    }

                    Text{
                        // horizontalAlignment: Text.AlignHCenter
                        Layout.alignment: Qt.AlignHCenter
                        text: description
                        font: mainFont.dapFont.medium14
                        color: currTheme.white
                    }

                    Item{
                        Layout.fillWidth: true
                    }
                }
            }

            DapSelector
            {
                id: nodeSwitch
                Layout.fillWidth: true
                Layout.topMargin: 16 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor

                textFont: mainFont.dapFont.medium12

                itemHorisontalBorder: 0
                itemWidthEnabled: true
                itemWidth: (width / modeModel.count) - viewerBorder / 2

                defaultIndex: app.nodeMode

                selectorModel: modeModel

                onItemSelected:
                {
                    if(app.nodeMode !== currentIndex)
                    {
                        app.nodeMode = currentIndex
                    }
                }
            }

            Text{
                Layout.topMargin: 8 * guiApp.scaleFactor
                Layout.maximumHeight: 18 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("You can change the mode in the settings menu")
                font: mainFont.dapFont.regular14
                color: currTheme.gray
            }

            Text
            {
                Layout.fillWidth: true
                Layout.topMargin: 8
                height: 16 * guiApp.scaleFactor
                visible: app.nodeMode === 1

                font: mainFont.dapFont.medium14
                color: currTheme.white
                verticalAlignment: Qt.AlignVCenter
                text: qsTr("RPC node address")
            }

            Item
            {
                height: 70 * guiApp.scaleFactor
                Layout.fillWidth: true
                visible: app.nodeMode === 1

                DapTextField
                {
                    id: inputRpcAddress
                    anchors.fill: parent
                    anchors.margins: 16 * guiApp.scaleFactor
                    defaultPlaceholderText: "<ip_address:port> or <domain_name>"
                    text: app.nodeURL
                    font: mainFont.dapFont.regular14
                    horizontalAlignment: Text.AlignLeft
                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4 * guiApp.scaleFactor
                    selectByMouse: true

                    regExpValidator: /^\S*$/

                    DapContextMenu{}
                }
            }

            DapRectangleLitAndShaded{
                id: notWorkTexts
                visible: nodeSwitch.currentIndex // - !local
                Layout.topMargin: 8 * guiApp.scaleFactor
                Layout.fillWidth: true
                color: currTheme.secondaryBackground
                radius: currTheme.frameRadius
                shadowColor: currTheme.shadowColor
                lightColor: currTheme.reflectionLight
                height: OS_WIN_FLAG ? 290 * guiApp.scaleFactor : 270 * guiApp.scaleFactor

                contentData:
                Text
                {
                    anchors.fill: parent
                    anchors.margins: 16 * guiApp.scaleFactor
                    font: mainFont.dapFont.medium11
                    wrapMode: Text.WordWrap
                    color: currTheme.gray
                    layer.enabled: true
                    anchors.bottomMargin: OS_WIN_FLAG ? 14 * guiApp.scaleFactor : 16 * guiApp.scaleFactor

                    text: {
                        qsTr("• Limited functionality of Web 3 API\n") +
                        qsTr("    - Sending conditional, JSON, and regular transactions does not work\n") +
                        qsTr("    - Creating vote and sending votes does not work\n") +
                        qsTr("    - Purchase of DEX orders does not work\n") +
                        qsTr("    - Staker and validator order creation commands do not work\n") +
                        qsTr("    - Commands for hold and take stake do not work\n") +
                        qsTr("• Limited functionality of DEX tab\n") +
                        qsTr("    - Create and purchase orders does not work\n") +
                        qsTr("• Master Node tab is not supported\n") +
                        qsTr("• Certificates tab is not supported\n") +
                        qsTr("• Console tab is not supported\n") +
                        qsTr("• Logs tab is not supported\n") +
                        qsTr("• dApps tab is not supported\n") +
                        qsTr("• Orders tab is not supported\n") +
                        qsTr("• Diagnostics tab is not supported")
                    }
                }
            }

            RowLayout
            {
                Layout.topMargin: 3 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                spacing: 0

                Image{
                    property bool checked: false

                    id: checkBoxImg
                    Layout.alignment: Qt.AlignVCenter
                    source: checked ? "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/ic_checkbox_on.png"
                                    : "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/ic_checkbox_off.png"
                    mipmap: true
                    sourceSize: Qt.size(46 * guiApp.scaleFactor,46 * guiApp.scaleFactor)

                    MouseArea{
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            checkBoxImg.checked = !checkBoxImg.checked
                        }
                    }
                }
                Text{
                    Layout.leftMargin: -5 * guiApp.scaleFactor
//                    verticalAlignment: checkBoxImg.verticalCenter
                    Layout.alignment: Qt.AlignVCenter
                    text:  qsTr("Don't ask again")
                    font: mainFont.dapFont.medium14
//                    lineHeightMode: Text.FixedHeight
//                    lineHeight: 16
                    color: currTheme.white

                    MouseArea{
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            checkBoxImg.checked = !checkBoxImg.checked
                        }
                    }
                }
            }


            DapButton
            {
                id: buttonAccept
                Layout.fillWidth: true
                Layout.topMargin: 3 * guiApp.scaleFactor
                Layout.bottomMargin: 16 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignBottom
                implicitHeight: 36 * guiApp.scaleFactor
                textButton: qsTr("Accept")
                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                onClicked:
                {
                    if(checkBoxImg.checked)
                    {
                        app.setDontShowNodeModeFlag(true);
                    }

                    hide()
                }
            }
        }
    }

    InnerShadow {
        anchors.fill: farmeActivate
        source: farmeActivate
        color: currTheme.reflection
        horizontalOffset: 1
        verticalOffset: 1
        radius: 0
        samples: 10
        opacity: farmeActivate.opacity
        fast: true
        cached: true
    }
    DropShadow {
        anchors.fill: farmeActivate
        source: farmeActivate
        color: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        radius: 10
        samples: 20
        opacity: farmeActivate.opacity ? 0.42 : 0
        cached: true
    }

    function hide(){
        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(){
        visible = true
        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}


