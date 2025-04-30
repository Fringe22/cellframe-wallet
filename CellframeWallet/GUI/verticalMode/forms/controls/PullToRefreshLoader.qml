import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property bool isRunning: false
    property alias source: indicatorImage.source
    property real rotationSpeed: 720
    property int duration: 2000

    width: 60 * guiApp.scaleFactor
    height: 60 * guiApp.scaleFactor
    visible: isRunning

    Image
    {
        id: indicatorImage
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        source: "qrc:/verticalMode/Resources/BlackTheme/icons/new/PullLoader.svg"
        sourceSize: Qt.size(32 * guiApp.scaleFactor, 32 * guiApp.scaleFactor)
        fillMode: Image.PreserveAspectFit

        rotation: 0

        SequentialAnimation {
            id: spinOnce
            running: false
            PropertyAnimation {
                target: indicatorImage
                property: "rotation"
                from: 0
                to: root.rotationSpeed
                duration: root.duration
                easing.type: Easing.Linear
            }
            onFinished: {
                root.isRunning = false
                indicatorImage.rotation = 0
            }
            onStarted:
            {
                root.isRunning = true
            }
        }
    }

    Text
    {
        anchors.top: indicatorImage.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8 * guiApp.scaleFactor
        anchors.topMargin: 8 * guiApp.scaleFactor

        // height: 20 * guiApp.scaleFactor

        verticalAlignment: Qt.AlignVCenter
        horizontalAlignment: Qt.AlignHCenter

        color: currTheme.gray
        text: qsTr("Data updating...")
        font: mainFont.dapFont.regular14
    }

    function start()
    {
        spinOnce.start()
    }
}
