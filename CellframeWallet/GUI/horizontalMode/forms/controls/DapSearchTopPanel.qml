import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
//import "qrc:/widgets"
//import "parts"



DapTopPanel {
    id: root
    property bool isVisibleSearch: true

    signal findHandler(string text)

    DapLoadingTopPanel
    {
    }

    Item{
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: guiApp.scale(36)
        anchors.topMargin: guiApp.scale(15)
        anchors.bottomMargin: guiApp.scale(15)

        width: guiApp.scale(224)

//        color: "transparent"
//        border.color: "green"
//        border.width: 1

        RowLayout{
            id: rowLay
            anchors.fill: parent
            spacing: guiApp.scale(10)
            height: guiApp.scale(24)

            // Frame icon search
            Image
            {
                visible: isVisibleSearch
                id: frameIconSearch

                height: guiApp.scale(20)
                width: guiApp.scale(20)
        //        fillMode: Image.PreserveAspectFit
                verticalAlignment: Image.AlignVCenter
                horizontalAlignment: Image.AlignHCenter
                mipmap: true

                source: "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/search.svg"
            }

            SearchInputBox {
                visible: isVisibleSearch
                id: searchBox

                bottomLineVisible: false
                regExpValidator:  /[0-9A-Za-z\-\_\:\.\,\(\)\?\@\s*]+/

                placeholderText: qsTr("Search")
                height: guiApp.scale(30)

                placeholderColor: currTheme.gray
                font: mainFont.dapFont.regular16

                onEditingFinished: {
                    filtering.clear()
                    root.findHandler(text)
                }

                filtering.waitInputInterval: 100
                filtering.minimumSymbol: 0
                filtering.onAwaitingFinished: {
                    root.findHandler(text)
                }
            }

            Item{Layout.fillWidth: true}
        }


        Rectangle {
            visible: isVisibleSearch
            height: guiApp.scale(1)
            anchors.top: rowLay.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: guiApp.scale(2)
            color: currTheme.input //currTheme.borderColor
        }
    }




//    //right Rectangle
//    Rectangle {
//        visible: isVisibleSearch
////        color: parent.color
//        height: parent.height
//        width: parent.radius
//        x: parent.width - width
//    }


}  //root

