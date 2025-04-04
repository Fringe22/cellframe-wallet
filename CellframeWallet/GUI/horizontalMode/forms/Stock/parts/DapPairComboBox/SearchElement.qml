import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQml
import "qrc:/widgets"


ColumnLayout
{
    property alias textField: searchBox

    signal findHandler(string text)

    id: root
    spacing: 0

    RowLayout {

        spacing: 0
        // Frame icon search
        Image
        {
            Layout.leftMargin: guiApp.scale(16)
            Layout.topMargin: guiApp.scale(8)
            id: frameIconSearch
            source: "icons/searchIcon.svg"
            mipmap: true
        }

        DapTextField {
            id: searchBox
            property int spacing: guiApp.scale(10)

            Layout.leftMargin: guiApp.scale(11)
            Layout.topMargin: guiApp.scale(8)

            regExpValidator:  /[0-9A-Za-z\-\_\:\.\,\(\)\?\@\\\/\s*]+/

            placeholderText: qsTr("Search")
            height: guiApp.scale(28)
            font: mainFont.dapFont.regular14
            placeholderColor: currTheme.gray

//            Connections{
//                target: logic
//                function onAwaitingFinished(text){ root.findHandler(text)}
//            }

            onTextChanged: modelTokenPair.setDisplayTextFilter(text)//logic.filter(text)

            //for mobile input
            onDisplayTextChanged: modelTokenPair.setDisplayTextFilter(text)//logic.filter(text)

            Keys.onReturnPressed: focus = true
        }
    }

    //separator
    Rectangle{
        Layout.fillWidth: true
        Layout.leftMargin: guiApp.scale(16)
        Layout.rightMargin: guiApp.scale(16)
        height: guiApp.scale(1)
        color: currTheme.input
    }
}

