import QtQuick 2.4
import QtQuick.Controls 2.5
import "qrc:/"
import "../../"
import "../controls"

DapPage {
    id: consoleTab
    property bool isConsoleRequest: false
    property bool isProcessing: false
    property double processingStartTs: 0

    property alias dapConsoleRigthPanel: consoleRigthPanel
    ///@detalis rAnswer Answer for the sended command
    property string rAnswer

    dapHeader.initialItem: DapConsoleTopPanel {}

    dapScreen.initialItem: DapConsoleScreen {
        id: consoleScreen
        processing: consoleTab.isProcessing
        //Set receivedAnswer of dapScreen to the external variable rAnswer for the displaying it in console
        receivedAnswer: rAnswer
        //Assign historyCommand of dapScreen with dapRightPanel.historyQuery for ability to use right history panel to send command to the console
        historyCommand: consoleRigthPanel.historyQuery

        onRunCommand: function (command) {
            isConsoleRequest = true;
            consoleTab.processingStartTs = Date.now();
            consoleTab.isProcessing = true;
            consoleModule.runCommand(command);
        }
    }

    dapRightPanel.initialItem: DapConsoleRightPanel {
        id: consoleRigthPanel
        commandQuery: consoleScreen.sendCommand
        processing: consoleTab.isProcessing
    }

    Connections {
        target: consoleModule
        function onSigCommandSent(cmd) {
            consoleScreen.sendCommand = cmd;
        }
        function onSigCommandCompleted() {
            var dt = Date.now() - consoleTab.processingStartTs;
            if (dt < 1000) {
                processingUnlockDelay.start();
            } else {
                consoleTab.isProcessing = false;
            }
        }
        // No-op: QML binds directly to consoleHistoryModel
    }

    Timer {
        id: processingUnlockDelay
        interval: 500
        repeat: false
        onTriggered: consoleTab.isProcessing = false
    }
}

