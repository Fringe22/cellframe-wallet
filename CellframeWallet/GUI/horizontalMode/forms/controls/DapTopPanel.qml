import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

Page
{
    id: control
    height: guiApp.scale(60)
    background: Rectangle {
        color: "transparent"
    }

    Rectangle {
        id: beckgrndRect
        anchors.fill: parent
        anchors.leftMargin: guiApp.scale(3)
        radius: 16
        color: currTheme.mainBackground

        Rectangle {
            height: control.height
            width: guiApp.scale(50)
            color: parent.color
            anchors {
                top: parent.top
                right: parent.right
            }
        }

        Rectangle {
            id: leftRect
            width: guiApp.scale(50)
            height: parent.height - parent.radius
            color: parent.color
            anchors {
                top: parent.top
                left: parent.left
            }
        }
        InnerShadow {
            anchors.fill: leftRect
            radius: 0
            samples: 16
            horizontalOffset: 1
            color: "#4C4B5A"
            source: leftRect
        }
    }

    DropShadow {
        anchors.fill: beckgrndRect
        verticalOffset: 3
        radius: 8.0
        samples: 17
        color: currTheme.shadowColor
        source: beckgrndRect
    }

    InnerShadow {
        anchors.fill: beckgrndRect
        radius: 0
        samples: 16
        horizontalOffset: 1
        color: "#4C4B5A"
        source: beckgrndRect
    }
}
