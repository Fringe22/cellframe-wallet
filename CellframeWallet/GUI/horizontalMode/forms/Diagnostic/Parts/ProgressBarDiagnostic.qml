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
        implicitWidth: 80 * guiApp.scaleFactor
        implicitHeight: 10 * guiApp.scaleFactor
    }

    contentItem: ProgressBarImpl {
        implicitHeight: 8 * guiApp.scaleFactor
        implicitWidth: 78 * guiApp.scaleFactor

        progress: progressBar.position
        color: progressBar.value < 40 ? currTheme.lightGreen
             : progressBar.value < 80 ? currTheme.orange
                                      : currTheme.red
    }
}
