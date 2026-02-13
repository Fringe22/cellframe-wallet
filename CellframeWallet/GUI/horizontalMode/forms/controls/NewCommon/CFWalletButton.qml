import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button
{
    id: control

    property string iconSource: ""
    property real iconSize: 16 * pt

    // Style properties
    property color backgroundColor: currTheme.secondaryBackground
    property color backgroundColorHover: currTheme.thirdBackground
    property color textColor: currTheme.white
    property color iconColor: currTheme.white

    // Padding calculation based on content
    readonly property real baseContentHeight: 20 * pt  // text line-height
    readonly property real actualContentHeight: Math.max(baseContentHeight, iconSize)
    readonly property real _verticalPadding: (48 * pt - actualContentHeight) / 2
    readonly property real _horizontalPadding: text === "" && iconSource !== "" 
        ? (48 * pt - iconSize) / 2  // icon-only: square button
        : 16 * pt                    // with text: standard padding

    implicitWidth: contentLayout.implicitWidth + leftPadding + rightPadding
    implicitHeight: 48 * pt
    leftPadding: _horizontalPadding
    rightPadding: _horizontalPadding
    topPadding: _verticalPadding
    bottomPadding: _verticalPadding

    font: mainFont.dapFont.medium14

    background: Rectangle
    {
        color: control.hovered ? control.backgroundColorHover : control.backgroundColor
        radius: 12 * pt

        Behavior on color
        {
            ColorAnimation { duration: 150 }
        }
    }

    contentItem: RowLayout
    {
        id: contentLayout
        spacing: 6 * pt

        Text
        {
            visible: control.text !== ""
            text: control.text
            font: control.font
            color: control.textColor
            verticalAlignment: Text.AlignVCenter
        }

        Image
        {
            visible: control.iconSource !== ""
            source: control.iconSource
            sourceSize: Qt.size(control.iconSize, control.iconSize)
            Layout.preferredWidth: control.iconSize
            Layout.preferredHeight: control.iconSize
        }
    }
}

