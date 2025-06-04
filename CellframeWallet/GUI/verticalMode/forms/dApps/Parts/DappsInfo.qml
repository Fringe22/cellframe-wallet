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

    heightForm: 330 * guiApp.scaleFactor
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

        RowLayout{
            Layout.topMargin: 50 * guiApp.scaleFactor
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

                enabled: model && model.urlPath.indexOf("https://")

                textButton: qsTr("Delete dApp")

                defaultColorNormal0: currTheme.red
                defaultColorNormal1: currTheme.red
                defaultColorHovered0: currTheme.redHover
                defaultColorHovered1: currTheme.redHover

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:{
                    dAppsModule.deactivatePlugin(model.name)

                    mainWindow.infoItem.showInfo(
                                0,0,
                                qsTr("dApp deleted"),
                                pathResources + pathTheme + "/icons/other/check_icon.png")

                    dapBottomPopup.hide()
                }
            }

            DapButton{
                id: activateOrDeactivatePlugin
                Layout.fillWidth: true
                Layout.minimumHeight: 36 * guiApp.scaleFactor
                Layout.maximumHeight: 36 * guiApp.scaleFactor

                textButton: model && model.status === "1" ? qsTr("Deactivate dApp") : qsTr("Activate dApp")

                implicitHeight: 36 * guiApp.scaleFactor
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked:{
                    if(model && model.status === "1")
                    {
                        dAppsModule.deactivatePlugin(model.name)

                        mainWindow.infoItem.showInfo(
                                    185 * guiApp.scaleFactor,0,
                                    qsTr("dApp deactivated"),
                                    pathResources + pathTheme + "/icons/other/check_icon.png")

                        dapBottomPopup.hide()
                    }
                    else
                    {

                        dapBottomPopup.push(pathForms + "/dApps/Parts/InstallDapp.qml")

                        dAppsModule.activatePlugin(model.name)

//                        mainWindow.infoItem.showInfo(
//                                    185,0,
//                                    "dApp deactivated",
//                                    "qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/check_icon.png")

//                        dapBottomPopup.hide()
                    }
                }
            }
        }
    }
}
