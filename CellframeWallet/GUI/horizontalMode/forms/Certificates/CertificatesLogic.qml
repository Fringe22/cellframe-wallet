import QtQuick 2.0
import DapCertificateManager.Commands 1.0


Item {
    id: root

//    property bool requestRunning: false
    property var currentInfo: ({})
    property string currentFilter: "All"

    Component.onCompleted: {
        certificatesModule.statusProcessing = true
    }

    Component.onDestruction:
    {
        certificatesModule.statusProcessing = false
    }

    Connections {
        target: certificatesModule

        // Individual signal handlers - no more switch statements!

        function onCreateCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error
            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if (!result) {
                console.error("createCertificate result is empty")
                return
            }

            if (result.status !== DapCertificateCommands.statusOK) {
                console.error("createCertificate failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
                return
            }

            if (!(typeof result.data === "object")) {
                console.error("createCertificate result.data not object")
                return
            }

            certificateNavigator.openCreateFinishedItem()
        }

        function onCopyCertificateResult(rcvData)
        {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error

            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if(!result)
            {
                console.error("importCertificate result is empty")
                return
            }

            if(result.status === DapCertificateCommands.statusOK)
            {
                showResultPopup(true, qsTr("Imported"))
            }
            else
            {
                console.error("importCertificate failed: %1".arg(result.errorMessage))
                showResultPopup(false, result.errorMessage)
            }
        }

        function onExportCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error
            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if (!result) {
                console.error("exportPublicCertificateToFile result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                if (!(typeof result.data === "object")) {
                    console.error("exportPublicCertificateToFile result.data not object")
                    return
                }
                showResultPopup(true, qsTr("Exported"))
            } else {
                console.error("exportPublicCertificateToFile failed: %1".arg(result.errorMessage))
                showResultPopup(false, qsTr("Error export certificate"))
            }
        }

        function onExportPublicCertificateToMempoolResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error
            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if (!result) {
                console.error("exportPublicCertificateToMempool result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                if (!(typeof result.data === "object")) {
                    console.error("exportPublicCertificateToMempool result.data not object")
                    return
                }
                
                // Success - certificate exported to mempool
            } else {
                console.error("exportPublicCertificateToMempool failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
            }
        }

        function onAddSignatureToCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("addSignatureToCertificate result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                // TODO: Implement signature addition logic
                console.log("addSignatureToCertificate completed successfully")
            } else {
                console.error("addSignatureToCertificate failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
            }
        }

        function onRemoveCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error
            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if (!result) {
                console.error("deleteCertificate result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                showResultPopup(true, qsTr("Certificate deleted"))
            } else {
                console.error("deleteCertificate failed: %1".arg(result.errorMessage))
                showResultPopup(false, qsTr("Error delete certificate"))
            }
        }

        function onPkeyShowResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            var error = jsonDocument.error
            
            if(error)
            {
                console.error("createCertificate error: %1".arg(error))
                messagePopup.smartOpen("Error", error.errorMessage)
                return
            }

            if (!result) {
                console.error("pkeyShow result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                // TODO: Implement pkey show logic
                console.log("pkeyShow completed successfully")
            } else {
                console.error("pkeyShow failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
            }
        }

        function onDumUpdated(filePath)
        {
            updateInfoModel(filePath)
        }

        function onErrorMessageSignal(message)
        {
            console.error("ERROR: %1".arg(message))
            messagePopup.smartOpen("Error", message)
        }
    }

    function updateInfoModel(filePath)
    {
        if(filePath === "")
        {
            return;
        }

        if(models.certificateInfo.filePath !== filePath && models.certificateInfo.filePath !== undefined)
        {
            return;
        }

        models.certificateInfo.clear()
        var object = certificatesModel.getObjectByFilePath(filePath)

        models.certificateInfo.append({
            key: "signature",
            keyView: qsTr("Signature type"),
            value: models.signatureKeyToViewName[object.signature],
            isCopy: false
        })

        models.certificateInfo.append({
            key: "name",
            keyView: qsTr("Title"),
            value: object.completeBaseName,
            isCopy: false
        })

        models.certificateInfo.append({
            key: "privacy",
            keyView: qsTr("Privacy"),
            value: object.privacy,
            isCopy: false
        })
          
        models.certificateInfo.append({
            key: "ownership",
            keyView: qsTr("Ownership"),
            value: object.ownership,
            isCopy: false
        })

        models.certificateInfo.append({
            key: "publicKey",
            keyView: qsTr("Public key"),
            value: object.publicKey,
            isCopy: true
        })

        for (var i in object.metadata) {
            var metadataElement = object.metadata[i]
            var keyView = models.metadataKeyToViewKey[metadataElement.key]

            models.certificateInfo.append({
                key: metadataElement.key,
                keyView: keyView ? keyView : (metadataElement.key || qsTr("Metadata")),
                value: metadataElement.value,
                isCopy: false
            })
        }

        models.certificateInfo.append({
            key: "filePath",
            value: object.filePath,
            isCopy: false
        })
    }


    function exportPublicCertificateToFile(index){     //index from certificates model
        var cert = models.certificates.get(index)
        console.info("FLOWPOINT exportPublicCertificateToFile")

        if (cert) {
            var certName = cert.completeBaseName

            certificatesModule.exportPublicCertificateToFile({
                                              "certName": certName,
                                              "newCertName": certName + "_public"})
        } else
            console.error("not valid index", index)
    }


    function exportPublicCertificateToMempool(index){     //index from certificates model
        var cert = models.certificates.get(index)
        console.info("FLOWPOINT exportPublicCertificateToMempool, index", index)

        if (cert && dapServiceController.CurrentNetwork !== "") {

        } else
            console.error("not valid index or network", index, dapServiceController.CurrentNetwork)
    }



    function deleteCertificate(index){     //index from certificates model
        var cert = models.certificates.get(index)
        console.info("FLOWPOINT deleteCertificate, index", index)

        if (cert)
        {
            certificatesModule.deleteCertificate({"pathCert": cert.filePath})
        }

        else
            console.error("not valid index", index)         //
    }

    function showResultPopup(status, text)
    {
        var icon = status ? "check_icon.png" : "no_icon.png"
        mainWindow.showInfoNotification(text, icon)
    }


    //TODO Import certificate
    //TODO Add signature to certificate



}  //root
