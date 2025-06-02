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
        text: qsTr("Window scale")
    }

    Item {
        height: 40 * guiApp.scaleFactor
        Layout.fillWidth: true

        RowLayout
        {
            anchors.fill: parent
            anchors.topMargin: 18 * guiApp.scaleFactor
//            anchors.bottomMargin: 16
            anchors.leftMargin: 32 * guiApp.scaleFactor
            anchors.rightMargin: 32 * guiApp.scaleFactor

            Text
            {
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                Layout.preferredHeight: 25 * guiApp.scaleFactor
                Layout.fillWidth: true
//                Layout.leftMargin: 13

                font: mainFont.dapFont.regular14
                color: currTheme.white
                verticalAlignment: Qt.AlignVCenter
                text: qsTr("Scale value")
            }

            DapDoubleSpinBox
            {
                id: scaleSpinbox

                Layout.alignment: Qt.AlignRight
                Layout.maximumWidth: 93 * guiApp.scaleFactor
                Layout.minimumWidth: 93 * guiApp.scaleFactor

                Layout.minimumHeight: 18 * guiApp.scaleFactor
                Layout.maximumHeight: 18 * guiApp.scaleFactor

                font: mainFont.dapFont.regular14

                realFrom: guiApp.scaleFactorMin
                realTo: guiApp.scaleFactorMax
                realStep: 0.05
                decimals: 2

                maxSym: 4

                value: Math.round(guiApp.scaleFactor*100)

                onValueChanged:
                {
                    rootWindow.autoResize = true
                    guiApp.scaleFactor = value * 0.01
                }
            }
        }
    }

    DapButton
    {
        id: resetScale

        focus: false
        enabled: guiApp.scaleFactor !== guiApp.scaleFactorBAse

        Layout.fillWidth: true

        Layout.minimumHeight: 26 * guiApp.scaleFactor
        Layout.maximumHeight: 26 * guiApp.scaleFactor

        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 20 * guiApp.scaleFactor

        textButton: qsTr("Reset scale")

        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onClicked: {
            guiApp.resetScaleFactor()
        }

        DapCustomToolTip{
            contentText: qsTr("Reset scale")
        }
    }

    DapButton
    {
        id: resetSize

        focus: false

        Layout.fillWidth: true

        Layout.minimumHeight: 26 * guiApp.scaleFactor
        Layout.maximumHeight: 26 * guiApp.scaleFactor

        Layout.leftMargin: 32 * guiApp.scaleFactor
        Layout.rightMargin: 32 * guiApp.scaleFactor
        Layout.topMargin: 10 * guiApp.scaleFactor
        Layout.bottomMargin: 10 * guiApp.scaleFactor

        textButton: qsTr("Reset window size")

        fontButton: mainFont.dapFont.medium14
        horizontalAligmentText: Text.AlignHCenter

        onClicked: {
            window.width = window.baseWidth * guiApp.scaleFactor
            window.height = window.baseHeight * guiApp.scaleFactor
        }

        DapCustomToolTip{
            contentText: qsTr("Reset window size")
        }
    }
}
