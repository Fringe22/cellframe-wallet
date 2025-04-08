import QtQuick 2.4
import QtQml
import QtQuick.Controls 2.4
import QtQuick.Layouts 1.3
import "qrc:/widgets"
import "../Chart"
import "../../../controls"

Page
{

    background: Rectangle{color:"transparent"}

    Item
    {
        id: headerItem
        height: 42 * guiApp.scaleFactor
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right

        HeaderButtonForRightPanels
        {
            id: itemButtonClose
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16 * guiApp.scaleFactor

            height: 20 * guiApp.scaleFactor
            width: 20 * guiApp.scaleFactor
            heightImage: 20 * guiApp.scaleFactor
            widthImage: 20 * guiApp.scaleFactor
            normalImage: "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross.svg"
            hoverImage:  "qrc:/horizontalMode/Resources/"+pathTheme+"/icons/other/cross_hover.svg"
            onClicked:
            {
                goToRightHome()
            }
        }

        Text
        {
            id: textHeader
            text: qsTr("Select a token")
            horizontalAlignment: Qt.AlignLeft
            anchors.left: itemButtonClose.right
            anchors.leftMargin: 10 * guiApp.scaleFactor
            anchors.verticalCenter: parent.verticalCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
        }
    }

    Item
    {
        id: searchItem
        height: 24 * guiApp.scaleFactor
        anchors.top: headerItem.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 20 * guiApp.scaleFactor
        anchors.rightMargin: 12 * guiApp.scaleFactor
        anchors.topMargin: 10 * guiApp.scaleFactor

        Image
        {
            id: searchIcon
            width: 20 * guiApp.scaleFactor
            height: 20 * guiApp.scaleFactor
            anchors.left: parent.left
            anchors.top: parent.top
            source: "qrc:/horizontalMode/Resources/"+ pathTheme +"/icons/other/search.svg"
            mipmap: true
        }

        DapTextField
        {
            id: searchBox
            height: 20 * guiApp.scaleFactor
            anchors.left: parent.left
            anchors.leftMargin: 26 * guiApp.scaleFactor
            anchors.top: parent.top
            anchors.right: parent.right
            backgroundColor: "transparent"
            regExpValidator:  /[0-9A-Za-z\-\_\:\.\,\(\)\?\@\\\/\s*]+/
            defaultPlaceholderText: qsTr("Search by name")
            placeholderColor: currTheme.input
            font: mainFont.dapFont.regular14
            bottomLineVisible: false

            onTextChanged:
            {
                modelTokensList.searchQuery(text)
            }

            Keys.onReturnPressed: focus = true

            Component.onCompleted: forceActiveFocus()
        }

        Rectangle
        {
            height: 1 * guiApp.scaleFactor
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            color: currTheme.input
        }
    }

    ListView
    {
        id: tokensListView
        anchors.top: searchItem.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.topMargin: 10 * guiApp.scaleFactor
        clip: true
        ScrollBar.vertical: ScrollBar { active: true }
        model: modelTokensList

        delegate:
            Item
        {
            id: tokenDelegate
            width: tokensListView.width
            height: 48 * guiApp.scaleFactor

            Rectangle
            {
                anchors.fill: parent
                color: area.containsMouse ? currTheme.rowHover : currTheme.secondaryBackground

                Text
                {
                    id: tokenName
                    height: 18 * guiApp.scaleFactor
                    width: 60 * guiApp.scaleFactor
                    anchors.left: parent.left
                    anchors.leftMargin: 16 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignLeft
                    font: mainFont.dapFont.medium14
                    text: displayText
                    color: currTheme.white
                }

                DapBigText
                {
                    id: rateText
                    height: 18 * guiApp.scaleFactor
                    anchors.left: tokenName.right
                    anchors.right: tokenText.left
                    anchors.leftMargin: 10 * guiApp.scaleFactor
                    anchors.rightMargin: 4 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlign: Text.AlignRight
                    textElement.elide: Text.ElideRight
                    textFont: mainFont.dapFont.medium14
                    fullText: rate
                }

                Text
                {
                    id: tokenText
                    height: 18 * guiApp.scaleFactor
                    anchors.right: parent.right
                    anchors.rightMargin: 15 * guiApp.scaleFactor
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    color: currTheme.white
                    font: mainFont.dapFont.medium14
                    text: token
                }

                Rectangle
                {
                    height: 1 * guiApp.scaleFactor
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    color: currTheme.mainBackground
                }

                MouseArea
                {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked:
                    {
                         goToRightHome()
                        if(type === "sell")
                        {
                            dexModule.setCurrentTokenSell(displayText)
                        }
                        else
                        {
                            dexModule.setCurrentTokenBuy(displayText)
                        }

                    }
                }
            }
        }

        Rectangle
        {
            height: 1 * guiApp.scaleFactor
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            color: currTheme.mainBackground
        }
    }
}

