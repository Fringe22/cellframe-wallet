import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "qrc:/widgets"

Rectangle {
    id: iconButton

    property string text: ""
    property string iconSource: ""
    property color backgroundDisabledColor: currTheme.gray
    property color backgroundColor: currTheme.thirdBackground
    property color backgroundHoverColor: currTheme.rowHover
    property color textColor: currTheme.white
    property color borderColor: currTheme.border
    property bool isDeleteButton: false
    property bool isLockButton: false
    property bool hovered: mouseArea.containsMouse

    signal clicked

    width: 100 * guiApp.scaleFactor
    height: 32 * guiApp.scaleFactor
    radius: 6 * guiApp.scaleFactor
    color: enabled ? (mouseArea.containsMouse ? backgroundHoverColor : backgroundColor) : backgroundDisabledColor
    border.width: 1
    border.color: borderColor

    // Override colors for special buttons
    Component.onCompleted: {
        if (isDeleteButton) {
            backgroundHoverColor = currTheme.red;
        } else if (isLockButton) {
            backgroundHoverColor = currTheme.mainButtonColorHover0;
        }
    }

    RowLayout {
        anchors.centerIn: parent
        spacing: 4 * guiApp.scaleFactor

        DapImageRender {
            Layout.alignment: Qt.AlignVCenter
            source: iconSource
            sourceSize.width: 20 * guiApp.scaleFactor
            sourceSize.height: 20 * guiApp.scaleFactor
            visible: iconSource !== ""
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: iconButton.text
            font: mainFont.dapFont.medium12
            color: (isDeleteButton && mouseArea.containsMouse) ? currTheme.white : textColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        onClicked: if(parent.enabled) iconButton.clicked()
    }
}
