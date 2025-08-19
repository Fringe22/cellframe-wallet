import QtQuick 2.4
import QtQuick.Controls 2.0
import QtQuick.Layouts 1.3
import Qt5Compat.GraphicalEffects
import "qrc:/"
import "../../"
import "MenuBlocks"
import "qrc:/widgets"

Page
{
    id: settingScreen

    property alias dapGeneralBlock: generalBlock

    signal createWalletSignal(bool restoreMode)
    signal nodeSettingsSignal()
    signal switchMenuTab(string tag, bool state)
    signal switchAppsTab(string tag, string name, bool state)


    background: Rectangle
    {
        color: currTheme.mainBackground
    }

    Item
    {
        id: control
        anchors.fill: parent

        RowLayout
        {
            anchors.fill: parent
            spacing: 24 * guiApp.scaleFactor

            ColumnLayout
            {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.minimumWidth: 327 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignTop
                spacing: 24 * guiApp.scaleFactor

                DapRectangleLitAndShaded
                {
                    property alias dapContent:content
                    visible: true

                    id:generalBlock
                    Layout.fillWidth: true
                    Layout.preferredHeight: content.implicitHeight
                    // Layout.maximumHeight: control.height - supportBlock.height - 24 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    radius: currTheme.frameRadius
                    shadowColor: currTheme.shadowColor
                    lightColor: currTheme.reflectionLight

                    Layout.minimumHeight: {
                        if(cellframeNodeWrapper.nodeServiceLoaded)
                            return 182 * guiApp.scaleFactor
                        return 126 * guiApp.scaleFactor
                    }

                    contentData: DapGeneralBlock{id:content}
                }

                DapRectangleLitAndShaded
                {
                    property alias dapContent: popupWindowsContent

                    id: popupWindowsBlock
                    Layout.fillWidth: true
                    Layout.preferredHeight: popupWindowsContent.implicitHeight
                    color: currTheme.secondaryBackground
                    radius: currTheme.frameRadius
                    shadowColor: currTheme.shadowColor
                    lightColor: currTheme.reflectionLight

                    Layout.minimumHeight: 105 * guiApp.scaleFactor

                    contentData: DapPopupWindowsBlock{id:popupWindowsContent}
                }

                DapRectangleLitAndShaded
                {
                    property alias dapContent: content1

                    id: supportBlock
                    Layout.fillWidth: true
                    Layout.preferredHeight: 266 * guiApp.scaleFactor
                    color: currTheme.secondaryBackground
                    radius: currTheme.frameRadius
                    shadowColor: currTheme.shadowColor
                    lightColor: currTheme.reflectionLight

                    Layout.minimumHeight: 266 * guiApp.scaleFactor

                    contentData: DapSupportBlock{id:content1}
                }
            }
            DapRectangleLitAndShaded
            {
                property alias dapContent:content2

                Layout.fillWidth: true
                Layout.preferredHeight: content2.implicitHeight
                Layout.maximumHeight: control.height

                id: appearanceBlock
                Layout.minimumWidth: 327 * guiApp.scaleFactor
                Layout.alignment: Qt.AlignTop
                color: currTheme.secondaryBackground
                radius: currTheme.frameRadius
                shadowColor: currTheme.shadowColor
                lightColor: currTheme.reflectionLight

                contentData: DapAppearanceBlock{id:content2}
            }
        }
    }
}
