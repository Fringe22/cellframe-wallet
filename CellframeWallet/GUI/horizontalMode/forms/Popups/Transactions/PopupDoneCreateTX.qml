import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"

BasePopupTransaction {

    property string verifyIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/verify_icon_88.svg"
    property string noVerifyIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/no_verify_icon_88.svg"
    property string queueIconSrc: "qrc:/otherQrc/otherQrc/gui_icons/queue_icon_88.svg"
    property string customIconSrc: ""

    property bool status: false
    property bool isQueue: false
    property string txHash: ""
    property string mainMessage: ""
    property string secondMessage: ""
    property string bottomMessage: qsTr("The transaction hash will be copied when you click the button")

    property alias mainTextItem: mainTextItem
    property alias secondTextItem: secondTextItem
    property alias bottomTextItem: bottomTextItem
    property alias bottomFrameItem: bottomFrameItem


    titleText: qsTr("")
    verticalScrollMode: ScrollBar.AlwaysOff

    function hasValue(v) { return v !== undefined && v !== null && v !== ""; }

    onShowSignal: {
        resetData();

        if (!savedData)
            return;

        status        = hasValue(savedData.status)        ? savedData.status        : status
        mainMessage   = hasValue(savedData.mainMessage)   ? savedData.mainMessage   : mainMessage
        secondMessage = hasValue(savedData.secondMessage) ? savedData.secondMessage : secondMessage
        bottomMessage = hasValue(savedData.bottomMessage) ? savedData.bottomMessage : bottomMessage
        txHash        = hasValue(savedData.txHash)        ? savedData.txHash        : txHash
        isQueue       = hasValue(savedData.isQueue)       ? savedData.isQueue       : isQueue
    }
    onHideSignal: {
        resetData();
    }


    content: Item {
        implicitWidth: 540 * guiApp.scaleFactor
        implicitHeight: 480 * guiApp.scaleFactor

        ColumnLayout
        {
            anchors.fill: parent
            anchors.leftMargin: 20 * guiApp.scaleFactor
            anchors.rightMargin: 20 * guiApp.scaleFactor
            spacing: 8 * guiApp.scaleFactor

            Item{Layout.fillHeight: true}

            DapImageLoader
            {
                id: imageMessage
                Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
                // Layout.topMargin: 122 * guiApp.scaleFactor
                innerWidth: 88 * guiApp.scaleFactor
                innerHeight: 88 * guiApp.scaleFactor
                source: customIconSrc !== "" ? customIconSrc
                                             : isQueue ? queueIconSrc
                                                       : status ? verifyIconSrc
                                                                : noVerifyIconSrc
            }

            Text
            {
                id: mainTextItem
                Layout.fillWidth: true
                Layout.leftMargin: 159 * guiApp.scaleFactor
                Layout.rightMargin: 159 * guiApp.scaleFactor
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                color: currTheme.white
                font: mainFont.dapFont.semiBold18
                text: mainMessage
            }

            Text
            {
                id: secondTextItem
                Layout.leftMargin: 159 * guiApp.scaleFactor
                Layout.rightMargin: 159 * guiApp.scaleFactor
                Layout.fillWidth: true

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WrapAnywhere
                color: currTheme.gray
                font: mainFont.dapFont.semiBold14
                text: secondMessage + txHash
            }


            Rectangle
            {
                id: bottomFrameItem

                Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                Layout.topMargin: 106 * guiApp.scaleFactor
                width: 368 * guiApp.scaleFactor
                height: 32 * guiApp.scaleFactor
                radius: 4 * guiApp.scaleFactor
                border.width: 1
                border.color: status ? currTheme.secondaryBackground
                                     : "transparent"
                color: status ? currTheme.mainBackground
                              : "transparent"
                Text
                {
                    visible: status // Hide when error (status === false)
                    id: bottomTextItem
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    color: currTheme.white
                    font: mainFont.dapFont.semiBold12
                    text: bottomMessage
                }
            }

            DapButton
            {
                id: buttonDone
                Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                implicitHeight: 36 * guiApp.scaleFactor
                implicitWidth: 132 * guiApp.scaleFactor
                textButton: qsTr("Done")
                horizontalAligmentText: Text.AlignHCenter
                verticalAligmentText: Text.AlignVCenter
                fontButton: mainFont.dapFont.semiBold15
                colorTextButton: currTheme.primaryBlack

                onClicked:
                {
                    if(status)
                        copyText("Hash copied", txHash)
                    hide()
                }
            }
        }
    }

    function resetData() {
        forceActiveFocus();
        txHash = "";
        status = false;
        isQueue = false;
        mainMessage = "";
        secondMessage = "";
        bottomMessage = qsTr("The transaction hash will be copied when you click the button");
    }
}
