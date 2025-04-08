import QtQuick 2.0
import QtQuick.Layouts 1.4
import Qt5Compat.GraphicalEffects

Rectangle{
    color: currTheme.mainBackground
    anchors.fill: parent

    RowLayout{
        anchors.fill: parent
//        anchors.leftMargin: 278 

        Image {
            id: under_cunstruct_img
            Layout.preferredWidth: 500 * guiApp.scaleFactor
            Layout.preferredHeight: 210.8 * guiApp.scaleFactor

            Layout.alignment: Qt.AlignTop

            Layout.leftMargin: (parent.width - width) / 2 - 18 * guiApp.scaleFactor
            Layout.topMargin: (parent.height - height) / 2 - 24 * guiApp.scaleFactor

            source: "qrc:/horizontalMode/Resources/" + pathTheme + "/Illustratons/comingsoon_illustration.png"
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 500 * guiApp.scaleFactor
            sourceSize.height: 211 * guiApp.scaleFactor

            ColorOverlay {
                id: overlay
                anchors.fill: under_cunstruct_img
                source: under_cunstruct_img
                color: "#FFFF0000"
                visible: false
              }
        }

    }
}
