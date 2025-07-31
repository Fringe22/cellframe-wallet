import QtQuick 2.0
import DapCertificateManager.Commands 1.0


Item {
    id: root

//    property bool requestRunning: false

    Component.onCompleted: {
        certificatesModule.getCertificateList({})
    }

    Connections {
        target: certificatesModule

        // Individual signal handlers - no more switch statements!
        
        function onGetCertificateListResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("getCertificateList result is empty")
                return
            }

            if (result.status !== DapCertificateCommands.statusOK) {
                console.error("getCertificateList failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
                return
            }

            if (!Array.isArray(result.data)) {
                console.error("getCertificateList result.data not array")
                return
            }

            models.certificates.parseFromCertList(result.data)
        }

        function onCreateCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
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

            models.certificates.prependFromObject(result.data)
            models.certificates.clearSelected()
            certificateNavigator.openCreateFinishedItem()
            certificatesModule.getCertificateList({})
        }

        function onDumpCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("dumpCertificate result is empty")
                return
            }

            if (result.status !== DapCertificateCommands.statusOK) {
                console.error("dumpCertificate failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
                return
            }

            models.certificateInfo.clear()

            models.certificateInfo.append({   
                key: "signature",
                keyView: qsTr("Signature type"),
                value: models.signatureKeyToViewName[result.data.signature] 
            })
            
            models.certificateInfo.append({   
                key: "name",
                keyView: qsTr("Title"),
                value: result.data.name 
            })

            for (var i in result.data.metadata) {
                var metadataElement = result.data.metadata[i]
                var keyView = models.metadataKeyToViewKey[metadataElement.key]
                
                models.certificateInfo.append({
                    key: metadataElement.key,
                    keyView: keyView ? keyView : metadataElement.key,
                    value: metadataElement.value
                })
            }
        }

        function onImportCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("importCertificate result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                models.certificates.clearSelected()
                models.certificates.prependFromObject(result.data)
                showResultPopup(true, qsTr("Certificate imported"), 210 * guiApp.scaleFactor)
                certificatesModule.getCertificateList({})
            } else {
                console.error("importCertificate failed: %1".arg(result.errorMessage))
                showResultPopup(false, qsTr("Error import certificate"), 210 * guiApp.scaleFactor)
            }
        }

        function onExportPublicCertificateToFileResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("exportPublicCertificateToFile result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                if (!(typeof result.data === "object")) {
                    console.error("exportPublicCertificateToFile result.data not object")
                    return
                }
                
                models.certificates.clearSelected()
                models.certificates.prependFromObject(result.data)
                showResultPopup(true, qsTr("Certificate exported"), 210 * guiApp.scaleFactor)
                certificatesModule.getCertificateList({})
            } else {
                console.error("exportPublicCertificateToFile failed: %1".arg(result.errorMessage))
                showResultPopup(false, qsTr("Error export certificate"), 210 * guiApp.scaleFactor)
            }
        }

        function onExportPublicCertificateToMempoolResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("exportPublicCertificateToMempool result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                if (!(typeof result.data === "object")) {
                    console.error("exportPublicCertificateToMempool result.data not object")
                    return
                }
                
                certificatesModule.getCertificateList({})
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

        function onDeleteCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("deleteCertificate result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                models.certificates.removeByProperty("filePath", result.data.deletedFilePath)
                models.certificates.clearSelected()
                showResultPopup(true, qsTr("Certificate deleted"), 210 * guiApp.scaleFactor)
                certificatesModule.getCertificateList({})
            } else {
                console.error("deleteCertificate failed: %1".arg(result.errorMessage))
                showResultPopup(false, qsTr("Error delete certificate"), 210 * guiApp.scaleFactor)
            }
        }

        function onUpdateCertificateListResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("updateCertificateList result is empty")
                return
            }

            if (result.status !== DapCertificateCommands.statusOK) {
                console.error("updateCertificateList failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
                return
            }

            if (!Array.isArray(result.data)) {
                console.error("updateCertificateList result.data not array")
                return
            }

            models.certificates.parseFromCertList(result.data)
        }

        function onPkeyShowResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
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

        function onMoveCertificateResult(rcvData) {
            var jsonDocument = JSON.parse(rcvData)
            var result = jsonDocument.result
            
            if (!result) {
                console.error("moveCertificate result is empty")
                return
            }

            if (result.status === DapCertificateCommands.statusOK) {
                // Certificate moved successfully, refresh the list
                certificatesModule.getCertificateList({})
                console.log("moveCertificate completed successfully")
            } else {
                console.error("moveCertificate failed: %1".arg(result.errorMessage))
                messagePopup.smartOpen("Error", result.errorMessage)
            }
        }

        // Legacy signal for backward compatibility (if still needed)
        function onSignalImportFinished(status) {
            console.log("Legacy import signal received:", status)
        }
    }

    function createCertificate(certName, certType, metaData){     //metaData  is array of { type, , value }
        console.info("FLOWPOINT createCertificate", certName, certType)

        var createCertRequest = {
                                "certName": certName,
                                "signCert": certType
                                }

        for (var key in metaData) {
            createCertRequest[key] = metaData[key]
        }
        certificatesModule.createCertificate(createCertRequest)
    }

    function dumpCertificate(index){
        var cert = models.certificates.get(index)
        console.info("FLOWPOINT dumpCertificate, index", index)

        if (cert) {

            certificatesModule.dumpCertificate({
                                              "certName": cert.completeBaseName,
                                              "pathCert": cert.filePath})
        } else
            console.error("not valid index", index)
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

    function showResultPopup(status, text, width)
    {
        if(status)
        {
            mainWindow.infoItem.showInfo(
                        width,0,
                        mainWindow.width*0.5,
                        8 * guiApp.scaleFactor,
                        text,
                        pathResources + pathTheme + "/icons/other/check_icon.png")
        }
        else
        {
            mainWindow.infoItem.showInfo(
                        width,0,
                        mainWindow.width*0.5,
                        8 * guiApp.scaleFactor,
                        text,
                        pathResources + pathTheme + "/icons/other/no_icon.png")
        }
    }


    //TODO Import certificate
    //TODO Add signature to certificate



}  //root
