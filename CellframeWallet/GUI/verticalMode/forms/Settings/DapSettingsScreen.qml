import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/mode/vertical/verticalMode/"
import "../../"
import "MenuBlocks"
import "qrc:/widgets"

Page {
    id: settingScreen

    property alias dapGeneralBlock: generalBlock

    signal createWalletSignal(bool restoreMode)
    signal switchMenuTab(string tag, bool state)
    signal switchAppsTab(string tag, string name, bool state)
    hoverEnabled: true

    background: Rectangle {
        color: currTheme.mainBackground
    }

    Item {
        id: control
        anchors.fill: parent

        RowLayout {
            anchors.fill: parent
            spacing: 24 * guiApp.scaleFactor

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.minimumWidth: 327 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignTop
                spacing: 0

                DapRectangleLitAndShaded {
                    id: generalBlock
                    property alias dapContent: content
                    property int spacing: guiApp.scaleFactor * (72 + 39)
                    Layout.fillWidth: true
                    Layout.preferredHeight: content.implicitHeight
                    Layout.maximumHeight: control.height - spacing
                    color: currTheme.secondaryBackground
                    radius: currTheme.radiusRectangle
                    shadowColor: currTheme.shadowColor
                    lightColor: currTheme.reflectionLight

                    Layout.minimumHeight: 240 * guiApp.scaleFactor

                    contentData: DapGeneralBlock {
                        id: content
                    }
                }

                DapRectangleLitAndShaded {
                    id: popupWindowsBlock
                    property alias dapContent: popupWindowsContent
                    property int spacing: guiApp.scaleFactor * (72 + 39)
                    Layout.fillWidth: true
                    Layout.preferredHeight: popupWindowsContent.implicitHeight
                    Layout.maximumHeight: control.height - spacing
                    color: currTheme.secondaryBackground
                    radius: currTheme.radiusRectangle
                    shadowColor: currTheme.shadowColor
                    lightColor: currTheme.reflectionLight

                    Layout.minimumHeight: 105 * guiApp.scaleFactor
                    Layout.topMargin: 24 * guiApp.scaleFactor

                    contentData: DapPopupWindowsBlock {
                        id: popupWindowsContent
                    }
                }
            }
            /*            DapRectangleLitAndShaded
            {
                property alias dapContent:content1

                Layout.fillWidth: true
                Layout.preferredHeight: content1.implicitHeight
                Layout.maximumHeight: control.height

                id: appearanceBlock
                Layout.minimumWidth: 327
                Layout.alignment: Qt.AlignTop
                color: currTheme.backgroundElements
                radius: currTheme.radiusRectangle
                shadowColor: currTheme.shadowColor
                lightColor: currTheme.reflectionLight

                contentData: DapAppearanceBlock{id:content1}
            }*/
        }
    }
}
