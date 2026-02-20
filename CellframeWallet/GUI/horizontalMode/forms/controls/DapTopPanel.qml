import QtQuick 2.12
import QtQuick.Controls 2.12
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

Page {
    id: control

    // Loading state properties
    property bool isShowLoadProgress: false
    property int percentLoading: modulesController.nodeLoadProgress
    property bool isNodeWorking: modulesController.nodeIsConnected
    property bool doneDelay: false

    // Internal loading state
    property bool isLoading: !app.nodeMode ? (isShowLoadProgress && ((percentLoading < 100 || doneDelay))) : false

    height: 60 * guiApp.scaleFactor
    background: Rectangle {
        color: "transparent"
    }

    Rectangle {
        id: backgrndRect
        anchors.fill: parent
        anchors.leftMargin: 3 * guiApp.scaleFactor
        radius: 16
        color: currTheme.mainBackground

        Rectangle {
            height: control.height
            width: 50 * guiApp.scaleFactor
            color: parent.color
            anchors {
                top: parent.top
                right: parent.right
            }
        }

        Rectangle {
            id: leftRect
            width: 50 * guiApp.scaleFactor
            height: parent.height - parent.radius
            color: parent.color
            anchors {
                top: parent.top
                left: parent.left
            }
        }
        InnerShadow {
            anchors.fill: leftRect
            radius: 0
            samples: 16
            horizontalOffset: 1
            color: "#4C4B5A"
            source: leftRect
        }
    }

    // Loading UI elements at Page level - FULL OVERLAY (only when no wallets loaded)
    Rectangle {
        id: loadingOverlay
        width: parent.width / 2
        height: parent.height
        anchors.right: parent.right
        visible: (isLoading || (isShowLoadProgress && !isNodeWorking)) && walletModelList.count === 0
        z: 100
        color: currTheme.mainBackground

        Image {
            id: loaderFull
            width: 24 * guiApp.scaleFactor
            height: 24 * guiApp.scaleFactor
            anchors.right: parent.right
            anchors.rightMargin: 24 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            sourceSize: Qt.size(24 * guiApp.scaleFactor, 24 * guiApp.scaleFactor)
            smooth: true
            antialiasing: true
            fillMode: Image.PreserveAspectFit
            source: {
                if (app.nodeMode === 0) {
                    if (!cellframeNodeWrapper.nodeServiceLoaded)
                        return pathResources + pathTheme + "/icons/other/disabled-node_icon.svg";
                    else if (percentLoading >= 100 || doneDelay)
                        return pathResources + pathTheme + "/icons/other/check_icon.svg";
                    else
                        return pathResources + pathTheme + "/icons/other/loader_orange.svg";
                } else
                    return pathResources + pathTheme + "/icons/other/loader_orange.svg";
            }

            RotationAnimator {
                target: loaderFull
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: {
                    if (app.nodeMode === 0)
                        return percentLoading < 100 && !doneDelay && cellframeNodeWrapper.nodeServiceLoaded;
                    else
                        return !isNodeWorking;
                }

                onStopped: {
                    loaderFull.rotation = 0;
                }
            }
        }

        Text {
            id: nodeLoadingTextFull
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: loaderFull.left
            anchors.rightMargin: 8 * guiApp.scaleFactor
            font: mainFont.dapFont.regular14
            color: currTheme.white
            text: {
                if (app.nodeMode === 0) {
                    if (!cellframeNodeWrapper.nodeInstalled)
                        return qsTr("Node is not installed.");
                    else if (!cellframeNodeWrapper.nodeServiceLoaded)
                        return qsTr("The node services are disabled. They can be enabled in the Settings tab.");
                    else if (percentLoading >= 100 || doneDelay)
                        return qsTr("The node has loaded.");
                    else if (percentLoading)
                        return qsTr("The node is currently being launched ") + percentLoading + "/100%";
                    else if (isNodeWorking)
                        return qsTr("The node is currently being launched. Receving data from the node...");
                    else if (!isNodeWorking)
                        return qsTr("The node has stopped. Please start it to continue using the wallet.");
                    else
                        return qsTr("Unknown status node.");
                } else if (!isNodeWorking) {
                    return qsTr("No connection to the node. Trying to connect...");
                } else
                    return "";
            }
        }
    }

    // Compact connection lost indicator (when wallets ARE loaded - no overlay)
    // Hide when isCachedData is true - "Offline — cached data" indicator handles that case
    Row {
        id: connectionLostIndicator
        anchors.right: parent.right
        anchors.rightMargin: 24 * guiApp.scaleFactor
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8 * guiApp.scaleFactor
        visible: !isNodeWorking && walletModelList.count > 0 && !walletModule.isCachedData
        z: 100

        Text {
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.regular14
            color: currTheme.white
            text: qsTr("No connection to the node. Trying to connect...")
        }

        Image {
            id: loaderCompact
            width: 20 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            sourceSize: Qt.size(20 * guiApp.scaleFactor, 20 * guiApp.scaleFactor)
            smooth: true
            antialiasing: true
            fillMode: Image.PreserveAspectFit
            source: pathResources + pathTheme + "/icons/other/loader_orange.svg"

            RotationAnimator {
                target: loaderCompact
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: connectionLostIndicator.visible
            }
        }
    }

    // Progress bar at Page level
    Rectangle {
        id: progressBar
        width: doneDelay ? parent.width : parent.width / 100 * percentLoading
        height: 5 * guiApp.scaleFactor
        color: percentLoading < 100 && !doneDelay ? currTheme.orange : currTheme.lime
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 3 * guiApp.scaleFactor
        visible: isLoading
        z: 100
    }

    DropShadow {
        anchors.fill: backgrndRect
        verticalOffset: 3
        radius: 8.0
        samples: 17
        color: currTheme.shadowColor
        source: backgrndRect
    }

    InnerShadow {
        anchors.fill: backgrndRect
        radius: 0
        samples: 16
        horizontalOffset: 1
        color: "#4C4B5A"
        source: backgrndRect
    }

    // Loading logic and handlers
    Connections {
        target: modulesController
        function onNodeWorkingChanged() {
            if (isNodeWorking && !modulesController.isFirstLaunch()) {
                doneDelay = true;
                delayTimer.start();
            }
        }

    }

    Timer {
        id: delayTimer
        interval: 3000
        onTriggered: doneDelay = false
    }
}
