import QtQuick
import QtQuick.Controls
import DapCertificateManager.Commands 1.0
import QtQuick.Layouts
import "qrc:/widgets"
import "parts"
import "../../"
import "../controls"

Page {
    property alias dapDefaultRightPanel: defaultRightPanel
    property alias dapScreen: certificatesListView

    anchors.fill: parent

    background: Rectangle {
        color: currTheme.mainBackground
    }

    RowLayout {
        anchors.fill: parent
        spacing: 24 * guiApp.scaleFactor
        CertificatesListView {
            id: certificatesListView
            Layout.fillWidth: true
            Layout.fillHeight: true

            seletedCertificateAccessType: models.certificatesFind.accessKeyTypeIndex == 0 ? qsTr("Public") : models.certificatesFind.accessKeyTypeIndex == 1 ? qsTr("Private") : qsTr("Both")

            onSelectedIndex: function (index) {
                models.certificates.setSelectedIndex(index);
            }
        }   //certificatesListView

        DapCertificateAtcions {
            id: defaultRightPanel
            Layout.fillHeight: true
            Layout.minimumWidth: 350 * guiApp.scaleFactor
            Layout.maximumWidth: 350 * guiApp.scaleFactor
            visible: true
        }
    }
}
