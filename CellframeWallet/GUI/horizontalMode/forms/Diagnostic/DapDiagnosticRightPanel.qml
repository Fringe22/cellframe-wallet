import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "../controls"
import "qrc:/widgets"
import "Parts"

ColumnLayout {
    spacing: 24 * guiApp.scaleFactor

    DapRectangleLitAndShaded {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: diagnosticsModule.dataIsLoad

        color: currTheme.secondaryBackground
        radius: 12
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData: TrackedNodesBlock{}
    }

    DapRectangleLitAndShaded {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: diagnosticsModule.dataIsLoad

        color: currTheme.secondaryBackground
        radius: 12
        shadowColor: currTheme.shadowColor
        lightColor: currTheme.reflectionLight

        contentData: AllNodesBlock{}
    }
}
