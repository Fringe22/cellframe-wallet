import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import Qt.labs.platform 1.0
import "../../controls"
import "qrc:/widgets"
import "../../History"


DapRectangleLitAndShaded {

    id: root

    color: currTheme.mainBackground
    radius: currTheme.radiusRectangle
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight
    property alias canceledButton: canceledDownload
    property alias reloadButton: reloadDownload
    property alias closeButton: buttonClose

    property alias progress_text: bar_progress
    property alias progress_bar: bar_progress

    property alias name: _name.text
    property alias total: _total.text
    property alias download: _download.text
    property alias speed: _speed.text
    property alias time: _time.text
    property alias errors: _errors

    property bool isOpen: false

    //part animation on created and open
    visible: false
    opacity: visible ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation {
            duration: 100
            easing.type: Easing.InOutQuad
        }
    }
    ColumnLayout
    {
        anchors.fill: parent
        anchors.margins: 0
        spacing: 0

        //Name right panel
        Item {

            Layout.fillWidth: true
            height: guiApp.scale(68)
            Layout.alignment: Qt.AlignTop
            Layout.bottomMargin: 0

            RowLayout
            {
                id: rowHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: guiApp.scale(42)

                HeaderButtonForRightPanels{
                    Layout.topMargin: guiApp.scale(9)
                    Layout.bottomMargin: guiApp.scale(8)
                    Layout.leftMargin: guiApp.scale(24)

                    id: buttonClose
                    height: guiApp.scale(20)
                    width: guiApp.scale(20)
                    heightImage: guiApp.scale(20)
                    widthImage: guiApp.scale(20)

                    normalImage: "qrc:/verticalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
                    hoverImage:  "qrc:/verticalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
                }

                Text
                {
                    Layout.topMargin: guiApp.scale(12)
                    Layout.bottomMargin: guiApp.scale(8)
//                        Layout.leftMargin: 13 

                    id: textHeader
                    text: qsTr("Activating dApp")
                    verticalAlignment: Qt.AlignLeft
                    font: mainFont.dapFont.bold14
                    color: currTheme.textColor
                }
                Item {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                }
            }

            // Header dApp
            Rectangle
            {
                anchors.top: rowHeader.bottom
                anchors.left: parent.left
                anchors.right: parent.right

                color: currTheme.backgroundMainScreen
                height: guiApp.scale(30)

                Text
                {
                    id: _name
                    color: currTheme.textColor
                    text: qsTr("dApp")
                    font: mainFont.dapFont.medium12
                    horizontalAlignment: Text.AlignLeft
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: guiApp.scale(15)
                    anchors.topMargin: guiApp.scale(8)
                    anchors.bottomMargin: guiApp.scale(7)
                }
            }
        }

        DapProgressBar
        {
            id: bar_progress
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(41)
        }

        Text{

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            Layout.topMargin: guiApp.scale(5)

            id:_errors
            color: currTheme.placeHolderTextColor
            font: mainFont.dapFont.regular14
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignHCenter

            text: ""
        }

        RowLayout
        {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(47)

            Item {
                Layout.preferredHeight: guiApp.scale(80)
                Layout.preferredWidth: guiApp.scale(150)
                Layout.leftMargin: guiApp.scale(27)
                //Total
                Text{

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    id:_total


                    color: currTheme.textColor;
                    font: mainFont.dapFont.medium20
                    horizontalAlignment: Text.AlignHCenter
                }
                Text{

                    anchors.top: _total.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.topMargin: 7 

                    text: qsTr("TOTAL")

                    color: currTheme.placeHolderTextColor
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Item
            {
                Layout.preferredHeight: guiApp.scale(80)
                Layout.preferredWidth: guiApp.scale(150)
                Layout.rightMargin: guiApp.scale(25)

                //Speed
                Text{

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    id:_speed

                    color: currTheme.textColor;
                    font: mainFont.dapFont.medium20
                    horizontalAlignment: Text.AlignHCenter
                }
                Text{

                    anchors.top: _speed.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.topMargin: guiApp.scale(7)
                    anchors.rightMargin: guiApp.scale(6)

                    text: qsTr("SPEED")

                    color: currTheme.placeHolderTextColor
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        RowLayout
        {
            Layout.alignment: Qt.AlignTop
            Layout.fillWidth: true

            Item
            {
                Layout.preferredHeight: guiApp.scale(80)
                Layout.preferredWidth: guiApp.scale(150)
                Layout.leftMargin: guiApp.scale(25)
                //Download
                Text{

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    id:_download

                    color: currTheme.textColor;
                    font: mainFont.dapFont.medium20
                    horizontalAlignment: Text.AlignHCenter
                }
                Text{

                    anchors.top: _download.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.topMargin: guiApp.scale(7)

                    text: qsTr("DOWNLOAD")

                    color: currTheme.placeHolderTextColor
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Item
            {
                Layout.preferredHeight: guiApp.scale(80)
                Layout.preferredWidth: guiApp.scale(150)
                Layout.rightMargin: guiApp.scale(25)
                //Time remain
                Text{

                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right

                    id:_time

                    color: currTheme.textColor;
                    font: mainFont.dapFont.medium20
                    horizontalAlignment: Text.AlignHCenter
                }
                Text{

                    anchors.top: _time.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.topMargin: guiApp.scale(7)
                    anchors.rightMargin: guiApp.scale(4)


                    text: qsTr("TIME REMAIN")

                    color: currTheme.placeHolderTextColor
                    font: mainFont.dapFont.regular12
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        RowLayout
        {
            Layout.fillHeight: true
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(66)
            Layout.leftMargin: guiApp.scale(2)
            Layout.bottomMargin: guiApp.scale(108)
            spacing: guiApp.scale(17)

            DapButton
            {
                Layout.preferredHeight: guiApp.scale(36)
                Layout.preferredWidth: guiApp.scale(132)
                Layout.leftMargin: guiApp.scale(35)

                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(132)
//                radius: currTheme.radiusRectangle

                id:reloadDownload
                textButton: qsTr("Reload")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter
            }

            DapButton
            {
                Layout.preferredHeight: guiApp.scale(36)
                Layout.preferredWidth: guiApp.scale(132)

                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(132)
//                radius: currTheme.radiusRectangle

                id: canceledDownload
                textButton: qsTr("Cancel")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter
            }

        }
    }

}   //root



