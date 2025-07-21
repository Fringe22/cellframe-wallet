import QtQuick
import QtQml
import QtQuick.Layouts
import "qrc:/widgets"

Item
{
    property string nameWallet:""
    property string warningText1:""
    property string warningText2:""
    property var onContinue

    id: popup

    function handleCheckboxState(checkbox) {
        checkbox.isChecked = !checkbox.isChecked

        if (!checkbox.isChecked) {
            continueBtn.enabled = false
        } else if (checkBox1.isChecked && checkBox2.isChecked) {
            continueBtn.enabled = true
        }
    }

    Rectangle
    {
        id: backgroundFrame
        anchors.fill: parent
        visible: opacity

        color: currTheme.popup
        opacity: 0.0

        MouseArea{
            anchors.fill: parent
            hoverEnabled: true
            onClicked: hide()
        }

        Behavior on opacity {NumberAnimation{duration: 100}}
    }

    Rectangle
    {
        id: farmeActivate
        anchors.centerIn: parent
        visible: opacity
        opacity: 0

        Behavior on opacity {NumberAnimation{duration: 200}}

        width: 298 * guiApp.scaleFactor
        height: 260 * guiApp.scaleFactor

        color: currTheme.popup
        radius: currTheme.popupRadius

        MouseArea
        {
            anchors.fill: parent
        }

        ColumnLayout
        {
            anchors.fill: parent
            // anchors.topMargin: 32 * guiApp.scaleFactor
            anchors.bottomMargin: 32 * guiApp.scaleFactor
            spacing: 0

            // Header
            Text
            {
                Layout.fillWidth: true
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                font: mainFont.dapFont.medium16
                color: currTheme.white
                text: qsTr("Confirm Creation")
                horizontalAlignment: Text.AlignHCenter
            }

            ColumnLayout{
                id: acceptedLayout
                Layout.fillWidth: true
                //height: 165 * guiApp.scaleFactor
                Layout.rightMargin: 16 * guiApp.scaleFactor
                spacing: 0

                Rectangle{
                    Layout.fillWidth: true
                    height: 1 * guiApp.scaleFactor
                    color: currTheme.mainBackground
                }

                RowLayout{
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40 * guiApp.scaleFactor
                    spacing: 0

                    Image
                    {
                        id: checkBox1
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: -10 * guiApp.scaleFactor
                        sourceSize.width: 50 * guiApp.scaleFactor
                        sourceSize.height: 50 * guiApp.scaleFactor
                        property bool isChecked: false
                        source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png"
                                          : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"

                        MouseArea{
                            anchors.fill: parent
                            onClicked: handleCheckboxState(checkBox1)
                        }
                    }

                    Text
                    {
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: warningText1
                        wrapMode: Text.WordWrap
                        MouseArea{
                            anchors.fill: parent
                            onClicked: handleCheckboxState(checkBox1)
                        }
                    }
                }

                RowLayout{
                    Layout.topMargin: 16 * guiApp.scaleFactor
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60 * guiApp.scaleFactor
                    spacing: 0

                    Image
                    {
                        id: checkBox2
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: -10 * guiApp.scaleFactor
                        sourceSize.width: 50 * guiApp.scaleFactor
                        sourceSize.height: 50 * guiApp.scaleFactor
                        property bool isChecked: false
                        source: isChecked ? pathResources + pathTheme + "/icons/other/ic_checkbox_on.png"
                                          : pathResources + pathTheme + "/icons/other/ic_checkbox_off.png"

                        MouseArea{
                            anchors.fill: parent
                            onClicked: handleCheckboxState(checkBox2)
                        }
                    }

                    Text
                    {
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: warningText2
                        wrapMode: Text.WordWrap
                        MouseArea{
                            anchors.fill: parent
                            onClicked: handleCheckboxState(checkBox2)
                        }
                    }
                }
            }

            RowLayout
            {
                id: layoutPeriod

                Layout.fillWidth: true
                Layout.topMargin: 24 * guiApp.scaleFactor
                Layout.leftMargin: 32 * guiApp.scaleFactor
                Layout.rightMargin: 32 * guiApp.scaleFactor
                DapButton
                {
                    id: cancelBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Cancel")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: false
                    onClicked:
                    {
                        hide()
                    }
                }

                DapButton
                {
                    id: continueBtn
                    Layout.fillWidth: true
                    implicitHeight: 40 * guiApp.scaleFactor
                    textButton: qsTr("Continue")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.regular14
                    selected: true
                    enabled: false
                    onClicked:
                    {
                        hide()
                        if (onContinue) {
                            onContinue()
                        }
                    }
                }
            }
        }
    }

    CustomDropShadow
    {
        anchors.fill: farmeActivate
        source: farmeActivate
        shadowColor: currTheme.shadowMain
        horizontalOffset: 5
        verticalOffset: 5
        opacity: farmeActivate.opacity ? 0.42 : 0
    }

    function hide()
    {
        backgroundFrame.opacity = 0.0
        farmeActivate.opacity = 0.0
        visible = false
    }

    function show(warning1, warning2, continueCallback)
    {
        warningText1 = warning1
        warningText2 = warning2
        onContinue = continueCallback
        visible = true

        checkBox1.isChecked = false
        checkBox2.isChecked = false
        continueBtn.enabled = false

        backgroundFrame.opacity = 0.4
        farmeActivate.opacity = 1
    }
}
