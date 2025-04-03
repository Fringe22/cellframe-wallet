import QtQuick 2.12
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects

Item{
    id: root
    property string text: ""
    property color textColor: currTheme.white
    property font textFont: mainFont.dapFont.medium12

    Item{
        anchors.fill: parent
        anchors.rightMargin: guiApp.scale(16)
        anchors.leftMargin: guiApp.scale(16)

        //background
        Rectangle
        {
            id: itemRect
            anchors.fill: parent
            color: currTheme.thirdBackground
//            color: "#a0a080"
            radius: 12
        }

        DropShadow {
            anchors.fill: itemRect
            source: itemRect
            color: currTheme.mainBlockShadowDrop
            horizontalOffset: 1
            verticalOffset: 1
            radius: 0
            samples: 0
            opacity: 0.49
            fast: true
            cached: true
        }
        InnerShadow {
            id: shadow
            anchors.fill: itemRect
            radius: 5
            samples: 10
            horizontalOffset: 3
            verticalOffset: 3
            color: currTheme.shadowMain
            opacity: 0.33
            source: itemRect
        }

        Text
        {
            anchors.fill: parent
            anchors.topMargin: guiApp.scale(1)
            anchors.leftMargin: guiApp.scale(14)
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignLeft
            color: root.textColor
            text: root.text
            font: root.textFont
        }
    }
}
