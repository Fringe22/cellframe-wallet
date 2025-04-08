import QtQuick
import "../../Certificates/parts/"

Item {
    property alias text:orderText.text

    property bool activeBtn: false
    property alias info_text: infoText

    width: root.width
    height: 40 * guiApp.scaleFactor
    anchors.left: parent.left
    anchors.leftMargin: 10 * guiApp.scaleFactor
    anchors.right: parent.right
    anchors.rightMargin: 10 * guiApp.scaleFactor

    Text {
        id: orderText
        x: 14 * guiApp.scaleFactor
        width: 612 * guiApp.scaleFactor
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        font: mainFont.dapFont.regular16
        color: currTheme.white
        elide: Text.ElideRight
        maximumLineCount: 1


    }

    MouseArea{
        id: delegateClicked
        width: parent.width
        height: parent.height
        hoverEnabled: true
        onClicked: {
            if(activeBtn)
                console.log(orderText.text + " clicked")
        }

        onEntered:
        {
            if(activeBtn){
                orderText.color = currTheme.lightGreen
                infoText.color = currTheme.lightGreen
                img.source = "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/back_hover.svg"
            }
        }

        onExited:
        {
            if(activeBtn)
            {
                orderText.color = currTheme.white
                infoText.color = currTheme.white
                img.source = "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/back.svg"
            }
        }
    }


    Text {
        id: infoText
        text: "0"
        height: parent.height
        anchors.right: parent.right
        anchors.rightMargin: activeBtn? 50 * guiApp.scaleFactor : 10 * guiApp.scaleFactor
        color: currTheme.white
        font: mainFont.dapFont.regular16
        verticalAlignment: Text.AlignVCenter
    }

    Item{
//        property bool activeBtn: true
        id: infoButton
        anchors {
            left: orderText.right
            right: parent.right
        }
        height: parent.height
        visible: activeBtn? true : false

        Image{
            id: img
            anchors {
                right: infoButton.right
                rightMargin: 14 * guiApp.scaleFactor
                verticalCenter: parent.verticalCenter
            }
            source: "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/back.svg"
            width: 20 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            mirror: true
        }
    }

    Rectangle {
        id: bottomLine
        x: orderText.x
        y: parent.height
        width: 648 * guiApp.scaleFactor
        height: 1 * guiApp.scaleFactor
        color: currTheme.mainBackground
    }
}
