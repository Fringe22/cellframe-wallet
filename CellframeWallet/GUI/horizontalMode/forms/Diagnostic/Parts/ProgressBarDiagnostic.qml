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
        implicitWidth: guiApp.scale(80)
        implicitHeight: guiApp.scale(10)
    }

    contentItem: ProgressBarImpl {
        implicitHeight: guiApp.scale(8)
        implicitWidth: guiApp.scale(78)

        progress: progressBar.position
        color: progressBar.value < 40 ? currTheme.lightGreen
             : progressBar.value < 80 ? currTheme.orange
                                      : currTheme.red
    }
}
