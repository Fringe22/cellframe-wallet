import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "qrc:/widgets"
import "../../../controls"
import "../../"

ColumnLayout
{
    spacing: 0
    HeaderSection
    {
        Layout.fillWidth: true
        height: 30 * guiApp.scaleFactor
        text: qsTr("Orientation")
    }

    RowLayout
    {
        property bool isVertical: guiApp.guiMode == "vertical"

        id: orientationLayout
        Layout.topMargin: 30 * guiApp.scaleFactor
        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor
        spacing: 15 * guiApp.scaleFactor

        DapButton
        {
            Layout.fillWidth: true
            Layout.minimumHeight: 26 * guiApp.scaleFactor
            Layout.maximumHeight: 26 * guiApp.scaleFactor

            focus: false
            selected: !orientationLayout.isVertical
            textButton: qsTr("Horizontal")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:
            {
                if(!selected)
                {
                    orientationLayout.isVertical = !orientationLayout.isVertical
                    guiApp.guiMode = "horizontal"
                }
            }
        }

        DapButton
        {
            Layout.fillWidth: true
            Layout.minimumHeight: 26 * guiApp.scaleFactor
            Layout.maximumHeight: 26 * guiApp.scaleFactor

            focus: false
            selected: orientationLayout.isVertical
            textButton: qsTr("Vertical")
            fontButton: mainFont.dapFont.medium14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:
            {
                if(!selected)
                {
                    orientationLayout.isVertical = !orientationLayout.isVertical
                    guiApp.guiMode = "vertical"
                }
            }
        }
    }
}
