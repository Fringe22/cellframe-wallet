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
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.topMargin: 8 * guiApp.scaleFactor
            id: frameIconSearch
            source: "icons/searchIcon.svg"
            mipmap: true
        }

        DapTextField {
            id: searchBox
            property int spacing: 10 * guiApp.scaleFactor

            Layout.leftMargin: 11 * guiApp.scaleFactor
            Layout.topMargin: 8 * guiApp.scaleFactor

            regExpValidator:  /[0-9A-Za-z\-\_\:\.\,\(\)\?\@\\\/\s*]+/

            defaultPlaceholderText: qsTr("Search")
            height: 28 * guiApp.scaleFactor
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
        Layout.leftMargin: 16 * guiApp.scaleFactor
        Layout.rightMargin: 16 * guiApp.scaleFactor
        height: 1 * guiApp.scaleFactor
        color: currTheme.input
    }
}

