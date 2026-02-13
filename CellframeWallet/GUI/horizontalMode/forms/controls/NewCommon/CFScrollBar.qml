import QtQuick
import QtQuick.Controls

ScrollBar
{
    id: control

    // Style properties
    property color scrollColor: currTheme.gray
    property real inactiveOpacity: 0.4
    property real activeOpacity: 1.0
    property int animationDuration: 150
    property int widthScroll: 8 * pt

    width: widthScroll

    contentItem: Rectangle
    {
        implicitWidth: 4 * pt
        radius: 2 * pt
        color: control.scrollColor
        opacity: control.hovered || control.pressed ? control.activeOpacity : control.inactiveOpacity

        Behavior on opacity
        {
            NumberAnimation { duration: control.animationDuration }
        }
    }
}

