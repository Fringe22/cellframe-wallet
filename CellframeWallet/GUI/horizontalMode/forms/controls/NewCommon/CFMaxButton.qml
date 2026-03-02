import QtQuick
import QtQuick.Controls

Rectangle
{
    id: control

    // Signal emitted when button is clicked
    signal clicked()

    // Style properties
    property color backgroundColor: currTheme.primaryDark
    property color backgroundColorHover: currTheme.thirdBackground
    property color textColor: currTheme.primaryPurple
    property font textFont: mainFont.dapFont.semiBold12

    // Size
    implicitWidth: 40 * pt
    implicitHeight: 20 * pt
    radius: 4 * pt

    color: mouseArea.containsMouse ? backgroundColorHover : backgroundColor

    Behavior on color
    {
        ColorAnimation { duration: 150 }
    }

    Text
    {
        anchors.fill: parent
        text: qsTr("MAX")
        font: control.textFont
        color: control.textColor
        horizontalAlignment: Qt.AlignHCenter
        verticalAlignment: Qt.AlignVCenter
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: control.clicked()
    }
}

