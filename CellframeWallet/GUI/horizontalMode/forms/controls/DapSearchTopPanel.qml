import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3

//import "qrc:/widgets"
//import "parts"

DapTopPanel {
    id: root
    property bool isVisibleSearch: true

    signal findHandler(string text)

    // Enable loading progress display for this panel
    isShowLoadProgress: true

    Item {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: 36 * guiApp.scaleFactor
        anchors.topMargin: 15 * guiApp.scaleFactor
        anchors.bottomMargin: 15 * guiApp.scaleFactor

        width: 224 * guiApp.scaleFactor

        //        color: "transparent"
        //        border.color: "green"
        //        border.width: 1

        RowLayout {
            id: rowLay
            anchors.fill: parent
            spacing: 10 * guiApp.scaleFactor
            height: 24 * guiApp.scaleFactor

            // Frame icon search
            Image {
                id: frameIconSearch
                visible: isVisibleSearch

                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                //        fillMode: Image.PreserveAspectFit
                verticalAlignment: Image.AlignVCenter
                horizontalAlignment: Image.AlignHCenter
                mipmap: true

                source: pathResources + pathTheme + "/icons/other/search.svg"
            }

            SearchInputBox {
                id: searchBox
                visible: isVisibleSearch

                bottomLineVisible: false
                regExpValidator: /[0-9A-Za-z\-\_\:\.\,\(\)\?\@\s*]+/

                placeholderText: qsTr("Search")
                height: 30 * guiApp.scaleFactor

                placeholderColor: currTheme.gray
                font: mainFont.dapFont.regular16

                onEditingFinished: {
                    filtering.clear();
                    root.findHandler(text);
                }

                filtering.waitInputInterval: 100
                filtering.minimumSymbol: 0
                filtering.onAwaitingFinished: {
                    root.findHandler(text);
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }

        Rectangle {
            visible: isVisibleSearch
            height: 1 * guiApp.scaleFactor
            anchors.top: rowLay.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 2 * guiApp.scaleFactor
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

