import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"

DapBottomScreen {
    id: root

    property string walletName: dapBottomPopup.nameWall

    heightForm: 260 * guiApp.scaleFactor
    header.text: qsTr("Sure to Create Password?")

    dataItem: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        Text {
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 42 * guiApp.scaleFactor
            Layout.rightMargin: 42 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap

            text: qsTr("When restoring a wallet originally created without a password, \nno password will be requested")
            font: mainFont.dapFont.regular14
            color: currTheme.white
        }

        Item {
            Layout.fillHeight: true
        }

        DapButton {
            Layout.alignment: Qt.AlignVCenter | Qt.AlignHCenter | Qt.AlignBottom
            Layout.minimumHeight: 36 * guiApp.scaleFactor
            Layout.maximumHeight: 36 * guiApp.scaleFactor
            Layout.minimumWidth: 132 * guiApp.scaleFactor
            Layout.maximumWidth: 132 * guiApp.scaleFactor
            Layout.bottomMargin: 48  * guiApp.scaleFactor
            Layout.topMargin:    49  * guiApp.scaleFactor

            textButton: qsTr("Continue")
            horizontalAligmentText: Text.AlignHCenter
            fontButton: mainFont.dapFont.regular14
            selected: true

            onClicked: {
                console.log("Create password confirmation - wallet:", root.walletName);
                dapBottomPopup.push(pathForms + "/Settings/BottomForms/DapCreatePasswordForm.qml");
            }
        }
    }
}
