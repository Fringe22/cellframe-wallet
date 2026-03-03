import QtQuick
import QtQuick.Controls
import qmlclipboard 1.0

Item
{
    id: control

    // Text to copy to clipboard
    property string textToCopy: ""

    // Notification message shown after copy
    property string notificationText: qsTr("Copied")

    // Small mode uses small icon set, normal uses regular
    property bool small: false

    // Icon size
    property real iconSize: small ? 16 * pt : 20 * pt

    implicitWidth: iconSize
    implicitHeight: iconSize

    // Signal emitted after text is copied
    signal copied()

    property bool showDone: false

    readonly property string _iconPrefix: "qrc:/otherQrc/otherQrc/gui_icons/"

    QMLClipboard
    {
        id: internalClipboard
    }

    Image
    {
        id: iconImage
        anchors.fill: parent
        sourceSize: Qt.size(control.iconSize, control.iconSize)
        fillMode: Image.PreserveAspectFit
        source:
        {
            if (control.showDone)
            {
                return control._iconPrefix + (control.small
                    ? "copied_done_small_icon.svg"
                    : "copied_done_icon.svg")
            }
            if (mouseArea.containsMouse)
            {
                return control._iconPrefix + (control.small
                    ? "copied_hover_small_icon.svg"
                    : "copied_hover_icon.svg")
            }
            return control._iconPrefix + (control.small
                ? "copied_small_icon.svg"
                : "copied_icon.svg")
        }
    }

    Timer
    {
        id: doneTimer
        interval: 1000
        onTriggered: control.showDone = false
    }

    MouseArea
    {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked:
        {
            if (control.textToCopy.length > 0)
            {
                internalClipboard.setText(control.textToCopy)
                mainWindow.showInfoNotification(control.notificationText, "check_icon.png")
            }
            control.showDone = true
            doneTimer.restart()
            control.copied()
        }
    }
}
