import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "qrc:/widgets"
import "../../../"
import "../../controls"
import qmlclipboard 1.0

DapRectangleLitAndShaded
{
//    dapButtonClose.normalImageButton: pathResources + pathTheme + "/back_icon.png"
//    dapButtonClose.hoverImageButton:  pathResources + pathTheme + "/back_icon_hover.png"

//    dapButtonClose.heightImageButton: 14
//    dapButtonClose.widthImageButton: 13

    QMLClipboard {
        id: clipboard
    }

    property alias checkBox1: checkBox1
    property alias checkBox2: checkBox2
    property alias acceptedLayout: acceptedLayout

    property int fieldsNumber: logicWallet.is12Words ? 12 : 24

    property alias dapButtonClose: itemButtonClose

    property alias dapButtonAction: actionButton
    property alias dapButtonNext: nextButton

    property alias dapTextMethod: textMethod

    property alias dapWarningText1: warningText1
    property alias dapWarningText2: warningText2

    property alias dapWordsGrid: wordsGrid
    property alias dapBackupFileName: backupFileName

    property alias dapTextTopMessage: textTopMessage
//    property alias dapTextBottomMessage: textBottomMessage
    color: currTheme.secondaryBackground
    radius: currTheme.frameRadius
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    function handleCheckboxState(checkbox) {
        checkbox.isChecked = !checkbox.isChecked
        if (!checkbox.isChecked) {
            actionButton.enabled = false
            nextButton.enabled = false
        } else if (checkBox1.isChecked && checkBox2.isChecked) {
            // Check if all fields are filled
            var allFieldsFilled = true
            for (var i = 0; i < fieldsNumber; i++) {
                var field = wordsGrid.children[i].children[0]
                if (!field.text || field.text.trim() === "") {
                    allFieldsFilled = false
                    break
                }
            }
            actionButton.enabled = allFieldsFilled
        }
    }

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        spacing: 0

        //Header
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

                normalImage: pathResources + pathTheme + "/icons/other/back.svg"
                hoverImage:  pathResources + pathTheme + "/icons/other/back_hover.svg"
            }

            Text
            {
                id: textHeader
                text: qsTr("New wallet")
                verticalAlignment: Qt.AlignLeft
                anchors.left: itemButtonClose.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 10 * guiApp.scaleFactor

                font: mainFont.dapFont.bold14
                color: currTheme.white
            }
        }
        //Body
        Rectangle
        {
            id: frameMethod
            Layout.fillWidth: true
            color: currTheme.mainBackground
            height: 30 * guiApp.scaleFactor
            Text
            {
                id: textMethod
                color: currTheme.white
                text: qsTr("Recovery method: %1 words").arg(fieldsNumber)
                font: mainFont.dapFont.medium12
                horizontalAlignment: Text.AlignLeft
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 16 * guiApp.scaleFactor
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 60 * guiApp.scaleFactor
            Layout.margins: 16 * guiApp.scaleFactor
            Layout.alignment: Qt.AlignHCenter

            Text
            {
                id: textTopMessage
                anchors.fill: parent

                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
                color: currTheme.lightGreen
                wrapMode: Text.WordWrap
                font.family: "Quicksand"
                font.pixelSize: 12
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            contentWidth: parent.width
            contentHeight: wordsGrid.height + 20 * guiApp.scaleFactor

            ColumnLayout {
                width: parent.width
                spacing: 16 * guiApp.scaleFactor

                Grid {
                    id: wordsGrid

                    Layout.topMargin: 4 * guiApp.scaleFactor
                    Layout.bottomMargin: 20 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    Layout.leftMargin: 16 * guiApp.scaleFactor
                    Layout.rightMargin: 16 * guiApp.scaleFactor

                    columns: 2
                    columnSpacing: 8 * guiApp.scaleFactor
                    rowSpacing: 10 * guiApp.scaleFactor

                    visible: true

                    Repeater {
                        model: fieldsNumber

                        Item {
                            width: 155 * guiApp.scaleFactor
                            height: 43 * guiApp.scaleFactor

                            DapTextField {
                                anchors.fill: parent
                                text: index < wordsModel.length ? wordsModel[index] : ""
                                font: mainFont.dapFont.regular16
                                color: currTheme.placeHolderTextColor
                                backgroundColor: currTheme.mainBackground
                                horizontalAlignment: Text.AlignHCenter
                                borderWidth: 1 * guiApp.scaleFactor
                                borderRadius: 4 * guiApp.scaleFactor
                                selectByMouse: true
                                contextMenuEnabled: true

                                onTextChanged: {
                                    console.log("onTextChanged entered!!!")
                                    if (logicWallet.walletRecoveryType === "Words") {
                                        if (text !== wordsModel[index]) {
                                            if (walletHashManager.updateWord(text, index, walletInfo.password)) {
                                                dapButtonNext.enabled = false
                                                if (!logicWallet.restoreWalletMode) {
                                                    dapButtonAction.enabled = checkBox1.isChecked && checkBox2.isChecked
                                                }
                                                console.log("updateWord returned true")
                                            }
                                            else {
                                                dapButtonNext.enabled = false
                                                if (!logicWallet.restoreWalletMode) {
                                                    dapButtonAction.enabled = false
                                                }
                                            }
                                            console.log("Words model updated:", wordsModel)
                                        }
                                        else {
                                            console.log("text === wordsModel[index]", text, wordsModel[index])
                                        }
                                    }
                                }

                                DapContextMenu{
                                    onCustomPaste: {
                                        if (logicWallet.walletRecoveryType === "Words") {
                                            var words = clipboard.getText().split(" ")
                                            if (words.length === 1) {
                                                parent.paste()
                                            } else {
                                                dapButtonNext.enabled = walletHashManager.pasteWordsFromClipboard(walletInfo.password)
                                            }
                                        }
                                    }
                                }

                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_V && (event.modifiers & Qt.ControlModifier)) {
                                        event.accepted = true
                                        if (logicWallet.walletRecoveryType === "Words") {
                                            var words = clipboard.getText().split(" ")
                                            if (words.length === 1) {
                                                paste()
                                            } else {
                                                dapButtonNext.enabled = walletHashManager.pasteWordsFromClipboard(walletInfo.password)
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                z: 1
                                x: 8 * guiApp.scaleFactor
                                y: 4 * guiApp.scaleFactor
                                text: (index + 1).toString()
                                color: currTheme.lightGreen
                                font.family: "Quicksand"
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }

        Text
        {
            id: backupFileName
            Layout.fillWidth: true
            Layout.preferredHeight: 40 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor

            color: "#C7C6CE"
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            font: mainFont.dapFont.regular14
        }

        Item
        {
            id: frameBottom
            Layout.fillWidth: true
            Layout.fillHeight: true
        }

        ColumnLayout{
            id: bottomPlace
            Layout.alignment: Qt.AlignBottom
//            Layout.topMargin: 20
            Layout.fillWidth: true
            height: 262 * guiApp.scaleFactor
            spacing: 20 * guiApp.scaleFactor

            ColumnLayout{
                id: acceptedLayout
                Layout.fillWidth: true
                height: 165 * guiApp.scaleFactor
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
                        id: warningText1
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: ""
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
                        id: warningText2
                        Layout.fillWidth: true
                        font: mainFont.dapFont.regular14
                        color: currTheme.white
                        text: ""
                        wrapMode: Text.WordWrap
                        MouseArea{
                            anchors.fill: parent
                            onClicked: handleCheckboxState(checkBox2)
                        }
                    }
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.fillWidth: true
                Layout.preferredHeight: 96 * guiApp.scaleFactor
                Layout.leftMargin: 36 * guiApp.scaleFactor
                Layout.rightMargin: 35 * guiApp.scaleFactor
                spacing: 14 * guiApp.scaleFactor

                DapButton
                {
                    id: actionButton

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter

                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 132 * guiApp.scaleFactor
                    checkable: true
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    enabled: checkBox1.isChecked && checkBox2.isChecked
                }

                DapButton
                {
                    id: nextButton

                    enabled: false

                    Layout.bottomMargin: 40 * guiApp.scaleFactor
                    Layout.topMargin: 20 * guiApp.scaleFactor
                    Layout.alignment: Qt.AlignHCenter

                    implicitHeight: 36 * guiApp.scaleFactor
                    implicitWidth: 132 * guiApp.scaleFactor
                    textButton: qsTr("Next")
                    horizontalAligmentText: Text.AlignHCenter
                    indentTextRight: 0
                    fontButton: mainFont.dapFont.medium14

                    onClicked: {
                        dapWordsGrid.visible = true
                    }
                }
            }
        }
    }
}
