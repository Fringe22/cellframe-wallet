import QtQuick
import QtQuick.Layouts 1.3
import QtQuick.Controls 2.12
import qmlclipboard
import "qrc:/widgets"
import "../parts"
import "../../controls"

DapRectangleLitAndShaded {
    id: root
    property alias closeButton: itemButtonClose
    property alias certificateDataListView: certificateDataListView

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    QMLClipboard{
        id: clipboard
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            HeaderButtonForRightPanels{
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 16 * guiApp.scaleFactor

                id: itemButtonClose
                height: 20 * guiApp.scaleFactor
                width: 20 * guiApp.scaleFactor
                heightImage: 20 * guiApp.scaleFactor
                widthImage: 20 * guiApp.scaleFactor

                normalImage: pathResources + pathTheme + "/icons/other/cross.svg"
                hoverImage:  pathResources + pathTheme + "/icons/other/cross_hover.svg"
                onClicked: certificateNavigator.clearRightPanel()
            }

            Text
            {
                id: textHeader
                text: qsTr("Info about certificate")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }

        ListView {
            id: certificateDataListView
            Layout.topMargin: 8 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            spacing: 16 * guiApp.scaleFactor
            clip: true
            model: models.certificateInfo

            delegate: ColumnLayout
            {
                width: certificateDataListView.width
                visible: model.key !== "filePath"
                spacing: 5

                // First row: Title (keyView)
                Text {
                    id: titleText
                    Layout.fillWidth: true
                    font: mainFont.dapFont.regular12
                    color: currTheme.gray
                    text: model.keyView
                    wrapMode: Text.Wrap
                    height: 15 * guiApp.scaleFactor
                }

                // Second row: DapBigText with copy button on the right
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 2 * guiApp.scaleFactor

                    // DapBigText with value - calculate width to leave space for copy button
                    Text {
                        id: bigTextContent
                        Layout.fillWidth: true
                        height: 18 * guiApp.scaleFactor
                        font: mainFont.dapFont.regular14
                        color: model.isCopy && copyButtonMouseArea.containsMouse ? currTheme.lime : currTheme.white
                        horizontalAlignment: Text.AlignLeft
                        verticalAlignment: Text.AlignVCenter
                        wrapMode: Text.NoWrap
                        elide: Text.ElideMiddle
                        text: {
                            if (model.keyView === qsTr("Expiration date") || model.keyView === qsTr("Date of creation"))
                            {
                                var m_date = Date.fromLocaleDateString(Qt.locale(), model.value, "dd.MM.yyyy")
                                return m_date.toLocaleDateString(Qt.locale("en_En"), "MMMM d, yyyy")
                            }
                            else return model.value
                        }
                    }

                    // Copy button on the right (visible only when isCopy is true)
                    Image {
                        id: copyButtonImage
                        Layout.preferredWidth: 16 * guiApp.scaleFactor
                        Layout.preferredHeight: 16 * guiApp.scaleFactor
                        Layout.alignment: Qt.AlignVCenter

                        visible: model.isCopy === true
                        mipmap: true
                        source: copyButtonMouseArea.containsMouse ? 
                               pathResources + pathTheme + "/icons/other/copy_hover_small.svg" : 
                               pathResources + pathTheme + "/icons/other/copy_small.svg"

                        MouseArea {
                            id: copyButtonMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                showInfoNotification("Copied", "check_icon.png")
                                clipboard.setText(model.value);
                            }
                        }
                    }
                }
            }
        }
    }
}   //root



