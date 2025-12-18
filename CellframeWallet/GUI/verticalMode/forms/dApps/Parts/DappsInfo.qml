import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import Qt5Compat.GraphicalEffects
import QtQuick.Layouts 1.3
import Qt.labs.platform 1.0
import "../../controls"
import "../../History"
import "qrc:/widgets"

DapBottomScreen {

    property var model: selectedDapps && selectedDapps.count > 0 ? selectedDapps.get(0) : null

    heightForm: (model && model.status === "1" ? 400 : 330) * guiApp.scaleFactor
    header.text: qsTr("dApp info")

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.topMargin: 28 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 20 * guiApp.scaleFactor

        TextDetailsTx {
            title.text: qsTr("Name")
            content.text: model ? model.name : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Verified")
            content.text: model ? (model.verifed === "0" ? "No" : "Yes") : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Status")
            content.text: model ? (model.status === "1" ? "Active" : "Inactive") : ""
            title.color: currTheme.gray
        }
        TextDetailsTx {
            title.text: qsTr("Path")
            content.text: model ? model.urlPath : ""
            title.color: currTheme.gray
            copyButton.visible: true
//            copyButton.popupText: "Path copied"
        }

//        Item{Layout.fillHeight: true}

        // Open dApp button - only visible when activated
        DapButton{
            id: openDappButton
            Layout.topMargin: 30 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 31 * guiApp.scaleFactor
            Layout.rightMargin: 31 * guiApp.scaleFactor
            Layout.minimumHeight: 44 * guiApp.scaleFactor
            Layout.maximumHeight: 44 * guiApp.scaleFactor

            visible: model && model.status === "1"

            textButton: qsTr("Open dApp")

            defaultColorNormal0: "#22c55e"
            defaultColorNormal1: "#22c55e"
            defaultColorHovered0: "#16a34a"
            defaultColorHovered1: "#16a34a"

            implicitHeight: 44 * guiApp.scaleFactor
            fontButton: mainFont.dapFont.bold14
            horizontalAligmentText: Text.AlignHCenter

            onClicked:{
                console.log("[DappsInfo] Opening dApp:", model.name, "path:", model.urlPath)
                dapBottomPopup.hide()
                nativeAppOverlay.openApp(model.name, model.urlPath)
            }
        }

        RowLayout{
            Layout.topMargin: openDappButton.visible ? 16 * guiApp.scaleFactor : 50 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.leftMargin: 31 * guiApp.scaleFactor
            Layout.rightMargin: 31 * guiApp.scaleFactor
            Layout.bottomMargin: 48 * guiApp.scaleFactor
            spacing: 17 * guiApp.scaleFactor

            DapButton{
                id: deletePlug

                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                // Can only delete local dApps (file://), not remote ones (http:// or https://)
                enabled: model && model.urlPath && model.urlPath.indexOf("file://") === 0

                textButton: qsTr("Delete dApp")

                defaultColorNormal0: currTheme.red
                defaultColorNormal1: currTheme.red
                defaultColorHovered0: currTheme.redHover
                defaultColorHovered1: currTheme.redHover

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:{
                    console.log("[DappsInfo] Deleting dApp:", model.name)
                    // First deactivate, then delete
                    if (model.status === "1") {
                        dAppsModule.deactivatePlugin(model.name)
                    }
                    dAppsModule.deletePlugin(model.name)
                    mainWindow.showInfoNotification("dApp deleted", "check_icon.png")
                    dapBottomPopup.hide()
                }
            }

            DapButton{
                id: activateOrDeactivatePlugin
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: model && model.status === "1" ? qsTr("Deactivate") : qsTr("Activate")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:{
                    if(model && model.status === "1")
                    {
                        dAppsModule.deactivatePlugin(model.name)
                        mainWindow.showInfoNotification("dApp deactivated", "check_icon.png")
                        dapBottomPopup.hide()
                    }
                    else
                    {
                        // Check if this is a remote plugin that needs download
                        var needsDownload = model.urlPath && (model.urlPath.indexOf("http://") === 0 || model.urlPath.indexOf("https://") === 0)
                        
                        if (needsDownload) {
                            // Show progress popup for download
                            dapBottomPopup.push(pathForms + "/dApps/Parts/InstallDapp.qml")
                        }
                        
                        dAppsModule.activatePlugin(model.name)
                        
                        if (!needsDownload) {
                            // Local plugin - just show notification and close
                            mainWindow.showInfoNotification("dApp activated", "check_icon.png")
                            dapBottomPopup.hide()
                        }
                    }
                }
            }
        }
    }
}
