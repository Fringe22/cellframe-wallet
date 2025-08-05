import QtQuick

Image{

    signal clickUpdate()
    
    property bool isRunning: false
    property bool autoStart: false  // Automatic start by external signal
    
    function stop() {
        isRunning = false
    }
    
    function start() {
        isRunning = true
    }
    
    // Automatic animation control
    onAutoStartChanged: {
        if (autoStart) {
            start()
        } else {
            stop()
        }
    }

    id: indicator
    mipmap: true
    width: 28 * guiApp.scaleFactor
    height: 28 * guiApp.scaleFactor
    sourceSize: Qt.size(28 * guiApp.scaleFactor,28 * guiApp.scaleFactor)
    source: area.containsMouse ? pathResources + pathTheme + "/icons/other/icon_reload_hover.svg"
                               : pathResources + pathTheme + "/icons/other/icon_reload.svg"
    MouseArea{
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: !isRunning  // Disable button during execution
        onClicked: {
            clickUpdate()
            if (!isRunning) {
                singleAnimation.start()
            }
        }
    }

    RotationAnimator {
        id: infiniteAnimation
        target: indicator
        from: 0
        to: 360
        duration: 1000
        loops: Animation.Infinite
        running: isRunning

        onRunningChanged: {
            if (!running) {
                indicator.rotation = 0
            }
        }
    }
    
    RotationAnimator {
        id: singleAnimation
        target: indicator
        from: 0
        to: 360
        duration: 1000

        onRunningChanged: {
            if (!running) {
                indicator.rotation = 0
            }
        }
    }
}
