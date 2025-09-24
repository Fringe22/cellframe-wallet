import QtQuick
import QtQuick.Layouts 1.2
import QtQuick.Controls 2.2
import Qt.labs.platform 1.0
import "qrc:/widgets"
import "../controls"

DapRectangleLitAndShaded {
    id: root

    signal selectedAccessKeyType(int index)

    // property alias certificateAccessTypeRepeater: certificateAccessTypeRepeater

    property alias createCertificateButton: createCertificateButton
    property alias importCertificateButton: importCertificateButton
    property alias exportPublicCertificateToFileButton: exportPublicCertificateToFileButton
//    property alias exportPublicCertificateToMempoolButton: exportPublicCertificateToMempoolButton
    property alias addSignatureToCertificateButton: addSignatureToCertificateButton
    property alias deleteCertificateButton: deleteCertificateButton

    property bool certificateSelected: false
    property bool bothAccessTypeCertificateSelected: false

    // Storage for selected import location and file path
    property string selectedImportLocation: ""
    property string selectedFilePath: ""

    ListModel {
        id: accessKeyType
        property int selectedIndex: 0

        ListElement {
            name: qsTr("All")
            type: "all"
        }
        ListElement {
            name: qsTr("Wallet certificates")
            type: "w_cert"
        }
        ListElement {
            name: qsTr("Node certificates")
            type: "n_cert"
        }
        ListElement {
            name: qsTr("Public Wallet certificates")
            type: "pub_w_cert"
        }
        ListElement {
            name: qsTr("Private Wallet certificates")
            type: "priv_w_cert"
        }
        ListElement {
            name: qsTr("Public node certificates")
            type: "pub_n_cert"
        }
        ListElement {
            name: qsTr("Private node certificates")
            type: "priv_n_cert"
        }
    }

    function populateAccessKeyType()
    {
        accessKeyType.clear();
        if(app.nodeMode === 0)
        {
            accessKeyType.append({ name: qsTr("All"), type: "all" });
            accessKeyType.append({ name: qsTr("Wallet certificates"), type: "w_cert" });
            accessKeyType.append({ name: qsTr("Node certificates"), type: "n_cert" });
            accessKeyType.append({ name: qsTr("Public Wallet certificates"), type: "pub_w_cert" });
            accessKeyType.append({ name: qsTr("Private Wallet certificates"), type: "priv_w_cert" });
            accessKeyType.append({ name: qsTr("Public node certificates"), type: "pub_n_cert" });
            accessKeyType.append({ name: qsTr("Private node certificates"), type: "priv_n_cert" });
            comboboxNetwork.currentIndex = 0;
            certificatesModel.setFilterType("all");
        }
        else
        {
            // Keep original order subset: w_cert, then pub_w_cert, then priv_w_cert
            accessKeyType.append({ name: qsTr("Wallet certificates"), type: "w_cert" });
            accessKeyType.append({ name: qsTr("Public Wallet certificates"), type: "pub_w_cert" });
            accessKeyType.append({ name: qsTr("Private Wallet certificates"), type: "priv_w_cert" });
            comboboxNetwork.currentIndex = 0;
            certificatesModel.setFilterType("w_cert");
        }
    }

    function importCertificate(location)
    {
        if(location !== "" && selectedFilePath !== "")
        {
            certificatesModule.copyCertificate(selectedFilePath, location)
            selectedFilePath = "" // Clear the stored file path
        }
    }

    Connections {
        target: app
        function onNodeModeChanged() {
            populateAccessKeyType();
        }
    }

    Component.onCompleted: {
        populateAccessKeyType();
    }

    // Import location selection popup
    DapCertificateImportPopup
    {
        id: certificateImportPopup
        
        onSignalLocationSelected: function(location)
        {
            importCertificate(location)
        }
    }


    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    //part animation on created and open
    visible: false
    opacity: visible ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation {
            duration: 100
            easing.type: Easing.InOutQuad
        }
    }

    ButtonGroup {
        id: buttonGroup
    }


    contentData:
    ColumnLayout {
        id:frameRightPanel
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            Text {
                id: textHeader
                text: qsTr("Certificate settings")
                verticalAlignment: Qt.AlignLeft
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        Rectangle {
            // id: frameSenderWallet
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text {
                // id: textFrameSenderWallet
                color: currTheme.white
                text: qsTr("Filter")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Rectangle {
            id: frameSignatureType
            height: 42 * guiApp.scaleFactor
            color: "transparent"
            Layout.fillWidth: true
            Layout.margins: 10 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor

            DapCustomComboBox
            {
                id: comboboxNetwork

                anchors.centerIn: parent
                anchors.fill: parent
                anchors.leftMargin: 5 * guiApp.scaleFactor
                anchors.rightMargin: 5 * guiApp.scaleFactor
                backgroundColorShow: currTheme.secondaryBackground
                font: mainFont.dapFont.regular16
                model: accessKeyType
                defaultText: qsTr("All")

                onCurrentIndexChanged:
                {
                    var type = accessKeyType.get(currentIndex).type
                    certificatesModel.setFilterType(type)
                    logics.currentFilter = accessKeyType.get(currentIndex).name
                }

                Component.onCompleted:
                {
                    if(app.nodeMode === 0)
                        certificatesModel.setFilterType("all")
                    else
                        certificatesModel.setFilterType("w_cert")
                }
            }
        }

        Rectangle {
            // id: frameSenderWallet
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text {
                // id: textFrameSenderWallet
                color: currTheme.white
                text: qsTr("Actions")
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        ColumnLayout
        {
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.topMargin: 24 * guiApp.scaleFactor
            spacing: 20 * guiApp.scaleFactor

            DapButton {
                id: createCertificateButton
                textButton: qsTr("Create certificate")

                Layout.preferredHeight: 36 * guiApp.scaleFactor

                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: true

                onClicked:
                {
                    certificateNavigator.openCreateCertificateItem()
                }

                DapCustomToolTip{
                    contentText: qsTr("Create certificate")
                }
            }

            DapButton {
                id: recoveryCertificateButton
                textButton: qsTr("Recovery certificate")

                Layout.preferredHeight: 36 * guiApp.scaleFactor

                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: true

                onClicked:
                {
                    certificateNavigator.openCreateCertificateItem(true) // recovery mode
                }

                DapCustomToolTip{
                    contentText: qsTr("Recovery certificate from seed phrase")
                }
            }

            DapButton {
                id: importCertificateButton
                textButton: qsTr("Import certificate")
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                visible: true

                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: true

                onClicked:
                {
                    importFileDialog.open()
                }

                DapCustomToolTip{
                    contentText: qsTr("Import certificate")
                }
            }

            FileDialog
            {
                visible: false
                id: importFileDialog
                title: qsTr("Import certificate...")
                folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
                nameFilters: qsTr("Certificate (*.dcert)")
                defaultSuffix: "dcert"
                onAccepted:
                {
                    selectedFilePath = importFileDialog.files[0].toString();
                    if(app.nodeMode === 0 && modulesController.isNodeInstalled)
                    {
                        certificateImportPopup.showImportDialog("", selectedFilePath)
                    }
                    else
                    {
                        importCertificate("Wallet")
                    }
                }
            }

            DapButton {
                id: exportPublicCertificateToFileButton
                textButton: qsTr("Export private certificate to public")
                Layout.preferredHeight: 36 * guiApp.scaleFactor

                enabled: logics.currentInfo && Object.keys(logics.currentInfo).length > 0 && logics.currentInfo.privacy === "private"
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                onClicked:
                {
                    certificatesModule.exportCertificate(logics.currentInfo.filePath)
                }

                DapCustomToolTip{
                    contentText: qsTr("Export private certificate to public")
                }
            }


//            DapButton {
//                id: exportPublicCertificateToMempoolButton
//                textButton: qsTr("Export certificate to mempool") // qsTr("Export public certificate to mempool")
//                Layout.preferredHeight: 36

//                enabled: root.certificateSelected && modulesController.isNodeWorking
//                Layout.alignment: Qt.AlignHCenter
//                implicitHeight: 36
//                implicitWidth: 318

//                horizontalAligmentText: Text.AlignHCenter
//                indentTextRight: 0
//                fontButton: mainFont.dapFont.medium14

            //         onClicked:
            //         {
            //             logics.exportPublicCertificateToMempool(models.certificates.selectedIndex)
            //         }

//                DapCustomToolTip{
//                    contentText: qsTr("Export certificate to mempool")
//                }
//            }


            DapButton {
                id: addSignatureToCertificateButton //#373A42
                textButton: qsTr("Add signature to certificate")
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                visible: false

                enabled: root.certificateSelected && modulesController.nodeIsConnected
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                DapCustomToolTip{
                    contentText: qsTr("Add signature to certificate")
                }
            }

            DapButton {
                id: deleteCertificateButton
                textButton: qsTr("Delete certificate")
                Layout.preferredHeight: 36 * guiApp.scaleFactor

                enabled: logics.currentInfo && Object.keys(logics.currentInfo).length > 0 //&& logics.currentInfo.ownership !== "node"
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter

                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                onClicked:
                {
                    if(logics.currentInfo && logics.currentInfo.filePath)
                    {
                        certificatesModule.removeCertificate(logics.currentInfo.filePath)
                    }
                }

                DapCustomToolTip{
                    contentText: qsTr("Delete certificate")
                }
            }

            DapButton {
                id: exportCertificateButton
                textButton: qsTr("Export certificate")
                Layout.preferredHeight: 36 * guiApp.scaleFactor

                enabled: logics.currentInfo && Object.keys(logics.currentInfo).length > 0 //&& logics.currentInfo.ownership !== "node"
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 318 * guiApp.scaleFactor

                horizontalAligmentText: Text.AlignHCenter

                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                onClicked:
                {
                    exportFolderDialog.open()
                }

                DapCustomToolTip{
                    contentText: qsTr("Export certificate")
                }
            }

            FolderDialog
            {
                visible: false
                id: exportFolderDialog
                title: qsTr("Select destination folder")
                folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
                onAccepted:
                {
                    if(logics.currentInfo && logics.currentInfo.filePath)
                    {
                        var dest = exportFolderDialog.folder.toString();
                        certificatesModule.exportCertificateToDirectory(logics.currentInfo.filePath, dest);
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}  //root
