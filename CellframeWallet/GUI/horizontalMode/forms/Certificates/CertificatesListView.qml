import QtQuick
import QtQml
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3
import "parts"
import "qrc:/widgets"



DapRectangleLitAndShaded {
    id: root
    // property alias model: {}//list.model
    property alias delegateComponent: delegateComponent
    signal selectedIndex(int index)
    signal infoClicked(int index)
    
    property int currentSelectedIndex: -1  // Track selected item

    property string seletedCertificateAccessType: qsTr("Public")
    property bool infoTitleTextVisible: false
    property bool infoTitleTextVisibleClick: false

    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        Item
        {
            Layout.fillWidth: true
            height: 42 * guiApp.scaleFactor

            Text
            {
                anchors.fill: parent
                anchors.leftMargin: 16 * guiApp.scaleFactor
                anchors.verticalCenter: parent.verticalCenter
                font: mainFont.dapFont.bold14
                color: currTheme.white
                verticalAlignment: Qt.AlignVCenter
                text: qsTr("Certificates")
            }
        }

        Rectangle
        {
            Layout.fillWidth: true

            height: 30 * guiApp.scaleFactor
            color: currTheme.mainBackground

            RowLayout
            {
                anchors.fill: parent

                Text
                {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignLeft
                    font: mainFont.dapFont.medium12
                    color: currTheme.white
                    verticalAlignment: Qt.AlignVCenter
                    text: root.seletedCertificateAccessType
                }

                Text {
                    id: infoTitleText
                    Layout.alignment: Qt.AlignRight
                    Layout.rightMargin: 17 * guiApp.scaleFactor

                    verticalAlignment: Text.AlignVCenter
                    font: mainFont.dapFont.medium12
                    text: qsTr("Info")
                    opacity: root.infoTitleTextVisible || root.infoTitleTextVisibleClick? 1 : 0
                    color: currTheme.white

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 150
                        }
                    }
                }
            }
        }

        ListView
        {
            id: list
            Layout.fillHeight: true
            Layout.fillWidth: true
            model: certificatesModel
            delegate: delegateComponent
            clip: true
            currentIndex: currentSelectedIndex

            ScrollBar.vertical: ScrollBar {
                active: true
            }

            Component {
                id: delegateComponent

                Item {
                    width: list.width
                    height: 50 * guiApp.scaleFactor

                    Item {
                        anchors.fill: parent
                        anchors.leftMargin: 16 * guiApp.scaleFactor
                        anchors.rightMargin: 16 * guiApp.scaleFactor

                        MouseArea {
                            id: delegateClicked
                            anchors.fill: parent
                            hoverEnabled: true
                            property bool _entered: false
                            
                            onEntered: { _entered = true }
                            onExited: { _entered = false }
                            
                            onClicked: {
                                // console.log("[CertificatesListView] Delegate clicked, filePath:", model.filePath)
                                // var params = {
                                //     "directory": model.directory,
                                //     "pathCert": model.filePath,
                                //     "certName": model.completeBaseName
                                // }
                                // certificatesModule.dumpCertificate(params)
                                // var ind = index
                                // list.currentIndex = index
                                currentSelectedIndex = index
                                // certificateNavigator.openInfoItem(currentSelectedIndex)
                                // root.currentSelectedIndex = model.index
                                // root.selectedIndex(model.index)
                                // models.selectedAccessKeyType = model.accessKeyType
                                // root.infoTitleTextVisibleClick = true
                                // if (openedRightPanelPage == "Info" && model.index !== infoIndex)
                                //     certificateNavigator.clearRightPanel()
                            }
                            
                            onDoubleClicked: {
                                console.log("[CertificatesListView] Delegate double-clicked, filePath:", model.filePath)
                                getDumpCertificate(model)

                                root.infoClicked(model.index)
                            }
                        }

                        RowLayout {
                            anchors.fill: parent

                            Text {
                                id: certificateNameText
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.alignment: Qt.AlignLeft
                                verticalAlignment: Text.AlignVCenter
                                font: mainFont.dapFont.regular16
                                text: completeBaseName
                                elide: Text.ElideMiddle
                                maximumLineCount: 1
                                color: currTheme.white

                                ColorAnimation on color {
                                    to: currTheme.lime
                                    duration: 150
                                    running: delegateClicked._entered || (root.currentSelectedIndex === model.index)
                                }

                                ColorAnimation on color {
                                    to: currTheme.white
                                    duration: 150
                                    running: !delegateClicked._entered && (root.currentSelectedIndex !== model.index)
                                }

                                DapCustomToolTip {
                                    visible: delegateClicked.containsMouse ?  certificateNameText.implicitWidth > certificateNameText.width ? true : false : false
                                    contentText: certificateNameText.text
                                    textFont: certificateNameText.font
                                    onVisibleChanged: updatePos()
                                }
                            }

                            Image {
                                Layout.alignment: Qt.AlignRight
                                Layout.rightMargin: -2 * guiApp.scaleFactor
                                Layout.preferredHeight: 30 * guiApp.scaleFactor
                                Layout.preferredWidth: 30 * guiApp.scaleFactor
                                width: 30 * guiApp.scaleFactor
                                height: 30 * guiApp.scaleFactor
                                mipmap: true
                                source: pathResources + pathTheme + "/icons/other/ic_info.png"
                                opacity: (root.currentSelectedIndex === model.index) || delegateClicked._entered ? 1 : 0
                                onOpacityChanged: root.infoTitleTextVisible = opacity

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 50
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        getDumpCertificate(model)
                                        root.infoClicked(model.index)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: bottomLine
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.bottom
                            height: 1 * guiApp.scaleFactor
                            color: currTheme.mainBackground
                        }
                    }
                }
            }  //delegateComponent
        }
    }

    function getDumpCertificate(model)
    {
        if(model.signature === "")
        {
            var params = {
                "directory": model.directory,
                "pathCert": model.filePath,
                "certName": model.completeBaseName
            }
            certificatesModule.dumpCertificate(params)
        }
    }

}  //root
