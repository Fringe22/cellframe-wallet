import QtQuick
import QtQml
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"

Page {
    property bool isOpen: false
    property int indexUser
    property string webSite
    property real startY: parent.height
    property real stopY: parent.height - popup.height - networksPanel.height - 24 * guiApp.scaleFactor

    id: popup

    width: 328 * guiApp.scaleFactor
    height: checkButton.visible? 178 * guiApp.scaleFactor : 196 * guiApp.scaleFactor

    anchors.right: parent.right
    anchors.rightMargin: 24 * guiApp.scaleFactor

    y: startY

    Timer{
        property int counter: 0
        id: timer
        interval: 200
        repeat: true
        onTriggered: {
            if(counter === 20){
                running = false
                counter = 0
            }else{
                counter++
                popup.y = stopY
            }
        }
    }

    Connections{
        target: dapMainWindow
        function onChangeHeight() {
            startY = parent.height
            if(isOpen)
                timer.start()
            else
                y = startY
        }
    }

    visible: isOpen
    z: 10

    background: Item {
        Rectangle {
            id: rPopup
            width: parent.width
            height: parent.height
            visible: true
            color: currTheme.secondaryBackground
            radius: currTheme.frameRadius
        }

        CustomDropShadow {
            anchors.fill: rPopup
            source: rPopup
            shadowColor: currTheme.reflection
            horizontalOffset: -1
            verticalOffset: -1
            opacity: 1
        }
        CustomDropShadow {
            anchors.fill: rPopup
            source: rPopup
            shadowColor: currTheme.shadowColor
            horizontalOffset: 5
            verticalOffset: 5
            opacity: 1
        }
    }

    Behavior on y {
        NumberAnimation {
            duration: 200
        }
    }

    contentItem: ColumnLayout{

        spacing: 0

        HeaderButtonForRightPanels{
            Layout.alignment: Qt.AlignRight | Qt.AlignTop
            Layout.topMargin: 14.5 * guiApp.scaleFactor
            Layout.rightMargin: 14.5 * guiApp.scaleFactor
            height: 10 * guiApp.scaleFactor
            width: 10 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
            hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"

            onClicked:
            {
                clearAndClose()
            }
        }

        Text{
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("Request to work with a wallet")
            font: mainFont.dapFont.medium14
            color: currTheme.white
        }

        Text{
            id: infoText
            Layout.topMargin: 16 * guiApp.scaleFactor
            Layout.leftMargin: 31 * guiApp.scaleFactor
            Layout.rightMargin: 31 * guiApp.scaleFactor
            Layout.fillHeight: true
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font: mainFont.dapFont.regular14
            color: currTheme.white
        }

        DapButton{
            id: checkButton
            visible: false
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 24 * guiApp.scaleFactor
            implicitWidth: 132 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            textButton: qsTr("Check")
            fontButton: mainFont.dapFont.regular14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:{
                checkWebRequest()
                clearAndClose()
            }
        }

        RowLayout{
            id: buttonsLayout
            Layout.fillWidth: true
            Layout.bottomMargin: 24 * guiApp.scaleFactor

            spacing: 16 * guiApp.scaleFactor

            DapButton{
                id: leftBut
                Layout.alignment: Qt.AlignHCenter
                Layout.leftMargin: 24 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Allow")
                fontButton: mainFont.dapFont.regular14
                horizontalAligmentText: Text.AlignHCenter
                onClicked:{
                    console.log("Connection window the Allow button is clicked");
                    dapServiceController.webConnectRespond(true, indexUser)
                    eventMessage("Allowed")
                }
            }

            DapButton{
                id: righttBut
                Layout.rightMargin: 24 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                implicitHeight: 36 * guiApp.scaleFactor

                textButton: qsTr("Deny")
                fontButton: mainFont.dapFont.regular14
                horizontalAligmentText: Text.AlignHCenter
                onClicked: {
                    console.log("Connection window the Allow button is clicked");
                    dapServiceController.webConnectRespond(false, indexUser)
                    eventMessage("Denied")
                }
            }
        }
    }

    function eventMessage(reply)
    {
        logicMainApp.requestsMessageCounter--
        for(var i = 0; i < dapMessageBuffer.count; i++)
        {
            if(dapMessageBuffer.get(i).site === webSite)
            {
                dapMessageBuffer.remove(i)
                dapMessageLogBuffer.append({infoText: "The site " + webSite + " requests permission to work with your wallet",
                                            date: logicMainApp.getDate("yyyy-MM-dd, hh:mm ap"),
                                            reply: reply})
                break;
            }
        }
        clearAndClose()
    }

    function setDisplayText(isSingle, text, index)
    {
        if(isSingle)
        {
            buttonsLayout.visible = true
            checkButton.visible = false
            webSite = text
            indexUser = index
            infoText.text = qsTr("The site ") + text + qsTr(" requests permission to work with your wallet")
        }
        else
        {
            buttonsLayout.visible = false
            checkButton.visible = true
            infoText.text = qsTr("You have ") + text + qsTr(" requests permission to work with your wallet")

            if(isOpen)
                y = stopY
        }
    }

    function clearAndClose()
    {
        y = startY
        logicMainApp.delay(200, function(){
            isOpen = false
            webSite = ""
            indexUser = -1
            infoText.text = ""
        })
    }

    function open()
    {
        console.log("[Open] Open the connection window with the client via Web3");
        isOpen = true
        y = stopY
    }
}
