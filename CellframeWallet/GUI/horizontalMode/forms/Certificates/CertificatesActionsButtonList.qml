import QtQuick
import QtQuick.Layouts 1.2
import QtQuick.Controls 2.2
import Qt.labs.platform 1.0
import "qrc:/widgets"

Item {
    id: root

    signal selectedAccessKeyType(int index)

    property alias certificateAccessTypeRepeater: certificateAccessTypeRepeater

    property alias createCertificateButton: createCertificateButton
    property alias importCertificateButton: importCertificateButton
    property alias exportPublicCertificateToFileButton: exportPublicCertificateToFileButton
//    property alias exportPublicCertificateToMempoolButton: exportPublicCertificateToMempoolButton
    property alias addSignatureToCertificateButton: addSignatureToCertificateButton
    property alias deleteCertificateButton: deleteCertificateButton

    property bool certificateSelected: false
    property bool bothAccessTypeCertificateSelected: false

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

    ColumnLayout {
        id:frameRightPanel
        anchors.fill: parent
        spacing: 0

        Text {
            Layout.minimumHeight: guiApp.scale(35)
            Layout.maximumHeight: guiApp.scale(35)
            Layout.leftMargin: guiApp.scale(16)
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Filter")
        }

        ColumnLayout
        {
            Layout.leftMargin: guiApp.scale(3)
            Layout.topMargin: guiApp.scale(5)
            spacing: guiApp.scale(6)

            Repeater {
                id: certificateAccessTypeRepeater

                DapRadioButton {
                    id: buttonSelectionNothing
                    nameRadioButton: model.name
                    Layout.preferredHeight: guiApp.scale(46)
                    Layout.fillWidth: true
                    implicitHeight: indicatorInnerSize
                    indicatorSize: guiApp.scale(16)
                    indicatorInnerSize: guiApp.scale(46)
                    //spaceIndicatorText: 18
                    fontRadioButton: mainFont.dapFont.regular16
                    ButtonGroup.group: buttonGroup
                    checked: model.selected

                    onClicked: {
                        root.selectedAccessKeyType(model.index)
                    }
                }  //
            }  //
        }
        Text {
            id: actionsTitleText
            Layout.topMargin: guiApp.scale(27)
            Layout.leftMargin: guiApp.scale(16)
            Layout.minimumHeight: guiApp.scale(18)
            Layout.maximumHeight: guiApp.scale(18)
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Actions")
        }

        ColumnLayout
        {
            Layout.leftMargin: guiApp.scale(16)
            Layout.topMargin: guiApp.scale(24)
            spacing: guiApp.scale(20)

            DapButton {
                id: createCertificateButton
                textButton: qsTr("Create certificate")

                Layout.preferredHeight: guiApp.scale(36)

                Layout.alignment: Qt.AlignHCenter
                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(318)

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: modulesController.isNodeWorking

                DapCustomToolTip{
                    contentText: qsTr("Create certificate")
                }
            }

            DapButton {
                id: importCertificateButton
                textButton: qsTr("Import certificate")
                Layout.preferredHeight: guiApp.scale(36)
                visible: true   //TODO need clarification of the requirements

                Layout.alignment: Qt.AlignHCenter
                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(318)

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14
                enabled: modulesController.isNodeWorking

                onClicked:
                {
                    importFileDialog.open()
                }

                DapCustomToolTip{
                    contentText: qsTr("Import certificate")
                }
            }
            FileDialog {
                visible: false
                id: importFileDialog
                title: qsTr("Import certificate...")
                folder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
                nameFilters: qsTr("Certificate (*.dcert)")
                defaultSuffix: "dcert"
                onAccepted:
                {
                    var ind = 0;
                    certificatesModule.import(importFileDialog.files[ind])
                }
            }

            DapButton {
                id: exportPublicCertificateToFileButton
                textButton: qsTr("Export private certificate to public")
                Layout.preferredHeight: guiApp.scale(36)

                enabled: root.certificateSelected && bothAccessTypeCertificateSelected && modulesController.isNodeWorking
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(318)

                horizontalAligmentText: Text.AlignHCenter
                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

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

//                DapCustomToolTip{
//                    contentText: qsTr("Export certificate to mempool")
//                }
//            }


            DapButton {
                id: addSignatureToCertificateButton //#373A42
                textButton: qsTr("Add signature to certificate")
                Layout.preferredHeight: guiApp.scale(36)
                visible: false

                enabled: root.certificateSelected && modulesController.isNodeWorking
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(318)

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
                Layout.preferredHeight: guiApp.scale(36)

                enabled: root.certificateSelected && modulesController.isNodeWorking
                Layout.alignment: Qt.AlignHCenter
                implicitHeight: guiApp.scale(36)
                implicitWidth: guiApp.scale(318)

                horizontalAligmentText: Text.AlignHCenter

                indentTextRight: 0
                fontButton: mainFont.dapFont.medium14

                DapCustomToolTip{
                    contentText: qsTr("Delete certificate")
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}  //root
