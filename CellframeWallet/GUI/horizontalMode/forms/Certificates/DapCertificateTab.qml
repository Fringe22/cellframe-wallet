import QtQuick
import QtQml
import QtQuick.Controls 2.2
import DapCertificateManager.Commands 1.0
import QtQuick.Layouts 1.2
import "qrc:/widgets"
import "parts"
import "../../"
import "../controls"
import "RightPanels"

DapPage
{

    property alias dapCertScreen: certScreen
    property string openedRightPanelPage: "emptyRightPanel"
    property int infoIndex: -1
    property string filePathCash: ""

    Component{id: emptyRightPanel; Item{}}

    Utils {
        id: utils
    }

    CertificatesModels {
        id: models
    }

    CertificatesLogic{
        id: logics
    }

    QtObject {
        id: certificateNavigator

        function openCreateCertificateItem(isRecovery)
        {
            certScreen.dapDefaultRightPanel.visible = false
            dapRightPanelFrame.visible = true
            dapRightPanel.push(pathForms + "/Certificates/RightPanels/CreateCertificateItem.qml", {
                "isRecoveryMode": isRecovery || false
            })
            openedRightPanelPage = isRecovery ? "recoveryCertificate" : "createCertificate"
        }

        function openCreateFinishedItem()
        {
            certScreen.dapDefaultRightPanel.visible = false
            certScreen.dapScreen.infoTitleTextVisibleClick = false
            dapRightPanelFrame.visible = true
            dapRightPanel.push(pathForms + "/Certificates/RightPanels/CreateFinishedItem.qml", {"accept": "true", "titleText": "Certificate created\nsuccessfully"})
            openedRightPanelPage = "createFinished"
        }

        function openCreateCertificateWithSeedItem(createCertRequest)
        {
            certScreen.dapDefaultRightPanel.visible = false
            dapRightPanelFrame.visible = true
            dapRightPanel.push(pathForms + "/Certificates/RightPanels/DapCreateCertificateWithSeedForm.qml", {
                "createCertRequest": createCertRequest
            });
            openedRightPanelPage = "createCertificateWithSeed"
        }

        function openInfoItem(filePath)
        {
            if(filePathCash !== filePath)
            {
                filePathCash = filePath
                dapRightPanel.pop()
                logics.updateInfoModel(filePath)
                dapRightPanelFrame.visible = true
                certScreen.dapDefaultRightPanel.visible = false
                dapRightPanel.push(pathForms + "/Certificates/RightPanels/CertificateInfoItem.qml")
                openedRightPanelPage = "Info"
            }
        }

        function clearFilePath()
        {
            filePathCash = ""
        }

        function clearRightPanel()
        {
            clearFilePath()
            dapRightPanelFrame.visible = false
            certScreen.dapDefaultRightPanel.visible = true
            dapRightPanel.clear()
            dapRightPanel.push(emptyRightPanel)
            openedRightPanelPage = "emptyRightPanel"
            infoIndex = -1
        }
    }

    dapHeader.initialItem: DapSearchTopPanel
    {
        onFindHandler: {    //text
            models.certificatesFind.findString = text
            models.certificatesFind.accessKeyTypeIndex = models.accessKeyType.selectedIndex
            models.certificatesFind.update()
        }
    }

    dapScreen.initialItem: DapCertificateScreen {id: certScreen}

    dapRightPanel.initialItem: emptyRightPanel

    dapRightPanelFrame.visible: false

    Connections{
        target:certificatesModule
        function onSignalImportFinished(status)
        {
            certScreen.dapScreen.infoTitleTextVisibleClick = false
            if(status)
            {
                mainWindow.infoItem.showInfo(
                            220 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            "Certificate is imported",
                            pathResources + pathTheme + "/icons/other/check_icon.png")
            }
            else
            {
                mainWindow.infoItem.showInfo(
                            240 * guiApp.scaleFactor,0,
                            mainWindow.width*0.5,
                            8 * guiApp.scaleFactor,
                            "Certificate is not imported",
                            pathResources + pathTheme + "/icons/other/no_icon.png")
            }
        }
    }
}
