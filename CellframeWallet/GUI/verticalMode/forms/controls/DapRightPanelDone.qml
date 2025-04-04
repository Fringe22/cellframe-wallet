import QtQuick 2.4
import QtQml 2.12
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.4
import "qrc:/widgets"

DapRectangleLitAndShaded {
    property alias headerText: textHeader.text
    property alias messageText: textMessage.text
    property alias doneButton: buttonDone
    property alias messageImage: imageMessage.source

    property string iconOk:"qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/Verified.svg"
    property string iconBad:"qrc:/verticalMode/Resources/" + pathTheme + "/icons/other/no_icon.png"

    color: currTheme.backgroundElements
    radius: currTheme.radiusRectangle
    shadowColor: currTheme.shadowColor
    lightColor: currTheme.reflectionLight

    contentData:
    ColumnLayout
    {
        anchors.fill: parent
        anchors.leftMargin: 34 * guiApp.scaleFactor
        anchors.rightMargin: 34 * guiApp.scaleFactor
        spacing: 12 * guiApp.scaleFactor

        DapImageLoader
        {
            id: imageMessage
            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter
            Layout.topMargin: 140 * guiApp.scaleFactor
            innerWidth: 53 * guiApp.scaleFactor
            innerHeight: 53 * guiApp.scaleFactor
        }

        Text
        {
            id: textHeader
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            color: currTheme.textColor
            font: mainFont.dapFont.medium24
        }

        Text
        {
            id: textMessage
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: "#DADADA"
            font: mainFont.dapFont.regular16

            onTextChanged: {
                if(textMessage.implicitWidth > parent.width)
                    wrapMode = Text.WrapAnywhere
                else
                    wrapMode = Text.WordWrap
            }
        }

        Item
        {
            Layout.fillHeight: true
        }

        DapButton
        {
            id: buttonDone
            Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
            Layout.bottomMargin: 40 * guiApp.scaleFactor
            implicitHeight: 36 * guiApp.scaleFactor
            implicitWidth: 132 * guiApp.scaleFactor
            textButton: qsTr("Done")
            horizontalAligmentText: Text.AlignHCenter
            indentTextRight: 0
            fontButton: mainFont.dapFont.medium14
        }
    }
}
