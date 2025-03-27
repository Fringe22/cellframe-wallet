import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Basic.impl

ProgressBar {
    id: progressBar

    from: 0
    to: 100

    background: Rectangle {
        radius: 2
        color: "#ffffff"
        implicitWidth: 80
        implicitHeight: 10
    }

    contentItem: ProgressBarImpl {
        implicitHeight: 8
        implicitWidth: 78

        progress: progressBar.position
        color: progressBar.value < 40 ? currTheme.lightGreen
             : progressBar.value < 80 ? currTheme.orange
                                      : currTheme.red
    }
}
