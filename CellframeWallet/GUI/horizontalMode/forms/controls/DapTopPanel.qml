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

    // Loading UI elements at Page level
    // When cached wallet data is available, don't show full overlay — let cached data show through
    Rectangle {
        width: parent.width / 2
        height: parent.height
        anchors.right: parent.right
        visible: (isLoading || (isShowLoadProgress && !isNodeWorking)) && walletModelList.count === 0
        z: 100
        color: currTheme.mainBackground

        Image {
            id: loader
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
                target: loader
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
                    loader.rotation = 0;
                }
            }

            MouseArea {
                enabled: isLoading && (!isNodeWorking || doneDelay)
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    console.log("Wait loading node.");
                }
            }
        }

        Text {
            id: nodeLoadingText
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: loader.left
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

    // Cached data indicator — shown when wallet data comes from cache (offline)
    Rectangle {
        id: cachedDataIndicator
        height: parent.height
        width: cachedDataText.width + 48 * guiApp.scaleFactor
        anchors.right: parent.right
        anchors.rightMargin: 24 * guiApp.scaleFactor
        visible: walletModule.isCachedData && walletModelList.count > 0
        z: 100
        color: "transparent"

        Text {
            id: cachedDataText
            anchors.centerIn: parent
            font: mainFont.dapFont.regular12
            color: currTheme.orange
            text: qsTr("Offline — cached data")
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
