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

    property string nameDapp: ""

    heightForm: 700 * guiApp.scaleFactor
    header.text: qsTr("Install dApp")

    onClosedClicked:{
        dAppsModule.cancelDownload();
    }

    Connections{
        target: dAppsModule
        
        // Signal signature from C++: rcvProgressDownload(bool isCompleted, QString error, QString progressPercent, QString fileName, QString downloaded, QString total, QString timeRemain, QString speed)
        function onRcvProgressDownload(isCompleted, error, progressPercent, fileName, downloaded, total, timeRemain, speed)
        {
            console.log("[InstallDapp] Progress:", progressPercent, "file:", fileName, "error:", error)
            
            nameDapp = fileName

            _errors.text = error
            _progress.text = progressPercent + " %"
            _progress.currentValue = parseInt(progressPercent) || 0
            _name.text = fileName
            _download.value = downloaded
            _total.value = total
            _timeRemain.value = timeRemain
            _speed.value = speed

            if(error === "Connected" || error === "")
                _errors.color = currTheme.lightGreen
            else
                _errors.color = currTheme.red

            if(isCompleted)
            {
                canceledDownload.enabled = false
                reloadDownload.enabled = false
                closeButton.enabled = false

                var result = {
                    "success": true,
                    "headerText": "",
                    "errorMessage": fileName.replace(".zip", "") + "\n " + qsTr("successfuly installed!"),
                }

                logicMainApp.commandResult = result
                dapBottomPopup.push(pathForms + "/dApps/Parts/InstallDone.qml")
            }
        }
        
        function onRcvAbort()
        {
            var result = {
                "success": false,
                "headerText": qsTr("Cancel"),
                "errorMessage": qsTr("Operation canceled"),
            }

            logicMainApp.commandResult = result
            dapBottomPopup.push(pathForms + "/dApps/Parts/InstallDone.qml")
        }
    }

    dataItem:
    ColumnLayout{
        anchors.fill: parent
        anchors.margins: 16 * guiApp.scaleFactor
        anchors.topMargin: 9 * guiApp.scaleFactor
        anchors.bottomMargin: 0
        spacing: 0

        // Header dApp
        Text
        {
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop

            id: _name
            color: currTheme.white
            text: nameDapp
            font: mainFont.dapFont.regular14
            horizontalAlignment: Text.AlignHLeft
        }

        DapProgressBar
        {
            id: _progress
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.topMargin: 71 * guiApp.scaleFactor

            text: "0 %"
        }

        Text{

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            Layout.topMargin: 24 * guiApp.scaleFactor

            id:_errors
            color: currTheme.lightGreen
            font: mainFont.dapFont.regular14
            verticalAlignment: Qt.AlignVCenter
            horizontalAlignment: Qt.AlignHCenter

            text: qsTr("Connected")
        }

        GridLayout{
            Layout.alignment: Qt.AlignHCenter | Qt.AlignTop
            Layout.fillWidth: true
            Layout.topMargin: 56 * guiApp.scaleFactor
            rows: 2
            columns: 2

            ColumnTextItem{
                id: _total
                value: ""
                name: qsTr("Total")
            }

            ColumnTextItem{
                id: _speed
                value: ""
                name: qsTr("Speed")
            }
            ColumnTextItem{
                id: _download
                value: ""
                name: qsTr("Download")
            }
            ColumnTextItem{
                id: _timeRemain
                value: ""
                name: qsTr("Time remain")
            }
        }

        RowLayout
        {
            Layout.fillWidth: true
            Layout.topMargin: 88 * guiApp.scaleFactor
            spacing: 17 * guiApp.scaleFactor

            DapButton
            {
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                Layout.preferredWidth: 132 * guiApp.scaleFactor
                Layout.leftMargin: 35 * guiApp.scaleFactor

                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor

                id:reloadDownload
                textButton: qsTr("Reload")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    dAppsModule.reloadDownload();
                }
            }

            DapButton
            {
                Layout.preferredHeight: 36 * guiApp.scaleFactor
                Layout.preferredWidth: 132 * guiApp.scaleFactor

                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor

                id: canceledDownload
                textButton: qsTr("Cancel")
                fontButton: mainFont.dapFont.medium14
                horizontalAligmentText: Text.AlignHCenter

                onClicked: {
                    dAppsModule.cancelDownload();
                }
            }
        }

        Item{Layout.fillHeight: true}
    }
}
