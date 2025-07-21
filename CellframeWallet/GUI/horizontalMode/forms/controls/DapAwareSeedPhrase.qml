import QtQuick
import QtQml
import QtQuick.Layouts
import "qrc:/widgets"
import "../../"
import "../"

DapMessagePopup
{
    property string nameWallet:""
    property string warningText1:""
    property string warningText2:""
    property var onContinue

    id: popup

    width: 298 * guiApp.scaleFactor
    height: 292 * guiApp.scaleFactor

    function handleCheckboxState(checkbox) {
        checkbox.isChecked = !checkbox.isChecked

        if (!checkbox.isChecked) {
            continueBtn.enabled = false
        } else if (checkBox1.isChecked && checkBox2.isChecked) {
            continueBtn.enabled = true
        }
    }
    contentItem: ColumnLayout
    {
        anchors.fill: parent
        anchors.leftMargin: 16 * guiApp.scaleFactor
        anchors.rightMargin: 16 * guiApp.scaleFactor
        anchors.topMargin: 24 * guiApp.scaleFactor
        anchors.bottomMargin: 24 * guiApp.scaleFactor
        spacing: 0

        // Header
        Text
        {
            Layout.fillWidth: true
            font: mainFont.dapFont.medium16
            color: currTheme.white
            text: qsTr("Confirm Creation")
            horizontalAlignment: Text.AlignHCenter
        }

        RowLayout{
            Layout.topMargin: 24 * guiApp.scaleFactor
            Layout.fillWidth: true
            Layout.preferredHeight: 60 * guiApp.scaleFactor
            spacing: 0

            Image
            {
                id: checkBox1
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: -10 * guiApp.scaleFactor
                sourceSize.width: 46 * guiApp.scaleFactor
                sourceSize.height: 46 * guiApp.scaleFactor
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
                font: mainFont.dapFont.medium14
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
                sourceSize.width: 46 * guiApp.scaleFactor
                sourceSize.height: 46 * guiApp.scaleFactor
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
                font: mainFont.dapFont.medium14
                color: currTheme.white
                text: warningText2
                wrapMode: Text.WordWrap
                MouseArea{
                    anchors.fill: parent
                    onClicked: handleCheckboxState(checkBox2)
                }
            }
        }

        RowLayout
        {
            id: buttonLayout

            Layout.fillWidth: true
            Layout.topMargin: 24 * guiApp.scaleFactor
            Layout.rightMargin: 16 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            spacing: 10 * guiApp.scaleFactor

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
                    close()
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
                    if (onContinue) {
                        onContinue()
                    }
                    close()
                }
            }
        }
    }

    function show(warning1, warning2, continueCallback)
    {
        warningText1 = warning1
        warningText2 = warning2
        onContinue = continueCallback
        open()

        checkBox1.isChecked = false
        checkBox2.isChecked = false
        continueBtn.enabled = false
    }
}
