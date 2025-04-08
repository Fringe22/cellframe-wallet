import QtQuick
import QtQuick.Controls
import QtQuick.Layouts


/*

  need move to common module


*/



TextField {
    id: root

    property alias filtering: filtering
    property int spacing: 10 * guiApp.scaleFactor
    property bool bottomLineVisible: true


    implicitHeight: 27 * guiApp.scaleFactor
    implicitWidth: 230 * guiApp.scaleFactor
    font:mainFont.dapFont.regular14
    color: currTheme.textColor
    placeholderTextColor: currTheme.textColorGray

    background:
        Rectangle
        {
            border.width: 0
            color: currTheme.backgroundPanel
        }

    //bottom line
    Rectangle {
        visible: bottomLineVisible
        width: parent.width
        height: 1 
        y: parent.height
        color: currTheme.borderColor

        Behavior on width {
            NumberAnimation {
                duration: 100
                easing.type: Easing.InOutQuad
            }
        }
    }


    onTextChanged: {
        filtering.filter(text)
    }

    //for mobile input
    onDisplayTextChanged: {
        filtering.filter(text)
    }


    //optional
//            onAccepted: {
//                console.log("SearchInputBox.onAccepted:", text)
//            }

//            onEditingFinished: {
//                filtering.clear()
//                console.log("SearchInputBox.onEditingFinished:", text)
//            }


//            onTextEdited: {
//                console.log("SearchInputBox.onEdited:", text)
//            }


    TextInputFilter {
        id: filtering
        minimumSymbol: 3
        waitInputInterval: 500
        onAwaitingFinished: {
            //console.log("onAwaitingFinished:", text)
        }
    }




} // root




