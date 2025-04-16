import QtQuick
import QtQuick.Controls 2.0
import Qt5Compat.GraphicalEffects

Rectangle
{
    property bool isNodeWorking: modulesController.isNodeWorking

    property color mainColor: currTheme.secondaryBackground
    property color secondColor: currTheme.loadingPanel

    property bool spinerEnabled: false
    property bool radiusEnabled: false

    property bool fillEmptyItems: false

    property int radiusPower: 100
    property int emptyItemHeight: 32 * guiApp.scaleFactor

    id: mainRect
    anchors.fill: parent
    color: mainColor
    visible: !isNodeWorking
    z: parent.z + 10

    Image
    {
        id: spiner
        width: 48 * guiApp.scaleFactor
        height: 48 * guiApp.scaleFactor
        anchors.centerIn: parent
        sourceSize: Qt.size(48 * guiApp.scaleFactor,48 * guiApp.scaleFactor)
        smooth: true
        antialiasing: true
        fillMode: Image.PreserveAspectFit
        source: "qrc:/horizontalMode/Resources/" + pathTheme + "/icons/other/loader.svg"
        visible: spinerEnabled

        RotationAnimator
        {
            target: spiner
            from: 0
            to: 360
            duration: 1000
            loops: Animation.Infinite
            running: true
        }
    }

    ListView
    {
        id: view
        anchors.fill: parent
        clip: true
        model: fillEmptyItems ? (parent.height / emptyItemHeight - 1) : 1
        spacing: 6
        visible: fillEmptyItems || radiusEnabled

        delegate:Item
        {
            width: view.width
            height: fillEmptyItems ? emptyItemHeight : mainRect.height

            Rectangle
            {
                id: secondRect
                anchors.fill: parent
                anchors.leftMargin: radiusEnabled ? 0 : 16
                anchors.rightMargin: radiusEnabled ? 0 : 16
                anchors.topMargin: radiusEnabled ? 0 : 6
                anchors.bottomMargin: radiusEnabled ? 0 : 6
                radius: radiusPower
                color: secondColor

                layer.enabled: true
                layer.effect: OpacityMask
                {
                    maskSource: Rectangle
                    {
                        width: secondRect.width
                        height: secondRect.height
                        radius: secondRect.radius
                    }
                }

                data: Rectangle
                {
                    id: shimmer
                    width: parent.width / 4
                    height: parent.height
                    y: 0
                    x: -width
                    opacity: 0.4

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: secondColor }
                        GradientStop { position: 0.3; color: "#454A54" }
                        GradientStop { position: 0.6; color: "#4F5561" }
                        GradientStop { position: 1.0; color: secondColor }
                    }

                    NumberAnimation on x {
                        from: -shimmer.width
                        to: secondRect.width
                        duration: 1300
                        loops: Animation.Infinite
                        running: secondRect.visible
                    }
                }
            }
        }
    }

    MouseArea
    {
        enabled: parent.visible
        anchors.fill: parent
        hoverEnabled: true
        onClicked:
        {
            console.log("Wait loading node.")
        }
        onHoveredChanged: {}
    }
}
