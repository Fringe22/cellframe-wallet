import QtQuick
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import QtQuick.Controls
import QtQuick.Controls 2.12 as Controls
import "qrc:/widgets"
import "../parts"
import "../../controls"

DapRectangleLitAndShaded {
    id: root

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                id: itemButtonClose
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: navigator.clear()
            }

            Text
            {
                id: textHeader
                text: qsTr("New Token")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Name of token")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Rectangle
        {
            Layout.fillWidth: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            height: 53 * guiApp.scaleFactor
            color: "transparent"

            DapTextField
            {
                id: textInputNewTokenName
                anchors.verticalCenter: parent.verticalCenter
                defaultPlaceholderText: qsTr("Name of token")
                font: mainFont.dapFont.regular16
                horizontalAlignment: Text.AlignLeft
                anchors.fill: parent
                anchors.leftMargin: 10 * guiApp.scaleFactor
                anchors.rightMargin: 10 * guiApp.scaleFactor
                anchors.topMargin: 10 * guiApp.scaleFactor
                anchors.bottomMargin: 10 * guiApp.scaleFactor

                bottomLineVisible: true
                bottomLineSpacing: 6 * guiApp.scaleFactor
                bottomLineLeftRightMargins: 6 * guiApp.scaleFactor

                regExpValidator: /[0-9A-Za-z\.\-]+/

                selectByMouse: true
                DapContextMenu{}
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Select network")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Item
        {
            height: 56 * guiApp.scaleFactor
            Layout.fillWidth: true

            DapCustomComboBox {
                id: networks
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                model: dapModelTokens
                backgroundColorShow: currTheme.secondaryBackground

                mainTextRole: "network"
                font: mainFont.dapFont.regular16
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Select certificate")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Item
        {
            height: 56 * guiApp.scaleFactor
            Layout.fillWidth: true

            DapCustomComboBox {
                id: certificates
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.rightMargin: 16 * guiApp.scaleFactor
                model: certificatesModel
                backgroundColorShow: currTheme.secondaryBackground

                mainTextRole: "completeBaseName"
                font: mainFont.dapFont.regular16
            }
        }

        Rectangle {
            color: currTheme.mainBackground
            Layout.fillWidth: true
            height: 30 * guiApp.scaleFactor

            Text {
                color: currTheme.white
                text: qsTr("Total supply")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Item
        {
            Layout.fillWidth: true
            Layout.topMargin: 10 * guiApp.scaleFactor
            height: 60 * guiApp.scaleFactor

            Rectangle
            {
                anchors.fill: parent
                anchors.leftMargin: 33 * guiApp.scaleFactor
                anchors.rightMargin: 33 * guiApp.scaleFactor
                anchors.topMargin: 10 * guiApp.scaleFactor
                anchors.bottomMargin: 10 * guiApp.scaleFactor
                border.width: 1 * guiApp.scaleFactor
                radius: 4
                border.color: "#666E7D"
                color: "transparent"

                DapTextField
                {
                    id: textInputAmount
                    anchors.fill: parent
                    defaultPlaceholderText: "0.0"
                    regExpValidator: /[0-9]*\.?[0-9]{0,18}/
                    inputMethodHints: CURRENT_OS === "ios" ? Qt.ImhNone : Qt.ImhFormattedNumbersOnly
                    font: mainFont.dapFont.regular16
                    horizontalAlignment: Text.AlignRight

                    borderWidth: 1 * guiApp.scaleFactor
                    borderRadius: 4
                    placeholderColor: currTheme.white

                    selectByMouse: true
                    DapContextMenu{}
                    
                    Keys.onReturnPressed: focus = false
                    Keys.onEnterPressed: focus = false
                }
            }
        }


        Item
        {
            id: frameBottom
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        Text
        {
            id: error

            Layout.minimumHeight: 30 * guiApp.scaleFactor
            Layout.maximumHeight: 30 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            Layout.bottomMargin: 12 * guiApp.scaleFactor
            Layout.maximumWidth: 281 * guiApp.scaleFactor

            color: "#79FFFA"
            text: ""
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            visible: false
        }

        DapButton
        {
            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 163 * guiApp.scaleFactor

            Layout.bottomMargin: 40 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            textButton: qsTr("Create new token")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText:Qt.AlignCenter
            onClicked:{

                var supply = textInputAmount.text

                if(textInputNewTokenName.text === "")
                {
                    error.visible = true
                    error.text = qsTr("Empty token name")
                }
                else
                if (supply === "" || stringWorker.testAmount("0.0", supply))
                {
                    error.visible = true
                    error.text = qsTr("Zero supply.")
                }
                else
                {
                    error.visible = false
                    // requestToService("DapTokenDeclCommand", stringWorker.toDatoshi(supply),
                    //                                       networks.displayText,
                    //                                       textInputNewTokenName.text,
                    //                                       certificates.displayText)
                }
            }

            DapCustomToolTip {
                contentText: qsTr("Create new token")
            }
        }
    }

    Connections{
        target: dapServiceController
        function onResponseDeclToken(resultDecl)
        {
            logicTokens.commandResult = resultDecl
            navigator.done()
        }
    }
}




