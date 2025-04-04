import QtQuick
import QtQml
import QtQuick.Layouts
import "qrc:/widgets"

Item
{
    property string nameWallet:""
    property var nextWindowComponent

    id: popup

    Rectangle
    {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.popup
        opacity: 0.0

        MouseArea{
            anchors.fill: parent
            hoverEnabled: true
            onClicked: hide()
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle
    {
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 298 * guiApp.scaleFactor
        height: 218 * guiApp.scaleFactor

        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

        ColumnLayout
        {
            anchors.fill: parent
            anchors.topMargin: 32 * guiApp.scaleFactor
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 0

            Text
            {
                Layout.fillWidth: true
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: qsTr("Sure to Create Password?")
                font: mainFont.dapFont.medium16
                color: currTheme.white
                elide: Text.ElideMiddle
            }

            Text
            {
                id: textExpired
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignCenter
                Layout.topMargin: 16 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor

                color: currTheme.white
                text: qsTr("When restoring a wallet originally created without a password, no password will be requested")
                font: mainFont.dapFont.regular14
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
            }

            RowLayout
            {
                id: layoutPeriod

                Layout.fillWidth: true
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                DapButton
                {
                    id: cancelBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Cancel")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: false
                    onClicked:
                    {
                        hide()
                    }
                }

                DapButton
                {
                    id: continueBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Continue")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: true
                    onClicked:
                    {
                        hide()
                        nextWindowComponent.show(nameWallet)
                    }
                }
            }
        }
    }

    CustomDropShadow
    {
        anchors.fill: farmeActivate
        source: farmeActivate
        shadowColor: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        opacity: farmeActivate.opacity ? 0.42 : 0
    }

    function hide()
    {
        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(name_wallet, nextWindow, expired)
    {
        nextWindowComponent = nextWindow
        visible = true
        nameWallet = name_wallet
        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}
