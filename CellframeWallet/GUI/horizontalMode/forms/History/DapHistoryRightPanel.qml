import QtQuick
import QtQuick.Controls
import QtQuick.Layouts 1.2
import "qrc:/widgets"

Item
{
    id: historyRightPanel

    signal currentStatusSelected(string status)

    signal currentPeriodSelected(string period, bool isRange)

    ListModel
    {
        id: periodModel
        ListElement { name: qsTr("All time") }
        ListElement { name: qsTr("Today") }
        ListElement { name: qsTr("Yesterday") }
        ListElement { name: qsTr("Last week") }
        // ListElement { name: qsTr("this month") }
        // ListElement { name: qsTr("Custom range")}
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Text {
            Layout.minimumHeight: guiApp.scale(35)
            Layout.maximumHeight: guiApp.scale(35)
            Layout.leftMargin: guiApp.scale(16)
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Status")
        }

        ColumnLayout
        {
//            Layout.margins: 3
            Layout.leftMargin: guiApp.scale(3)
            Layout.topMargin: guiApp.scale(5)
            spacing: guiApp.scale(6)

            DapRadioButton
            {
                id: buttonSelectionAllStatuses
                Layout.fillWidth: true
                nameRadioButton: qsTr("All statuses")
                checked: true
                indicatorInnerSize: guiApp.scale(46)
                spaceIndicatorText: guiApp.scale(3)
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
//                    historyWorker.setCurrentStatus("All statuses")
                    currentStatusSelected("All statuses")
                }
            }

            DapRadioButton
            {
                id: buttonSelectionPending
                Layout.fillWidth: true
                nameRadioButton: qsTr("Pending")
                indicatorInnerSize: guiApp.scale(46)
                spaceIndicatorText: guiApp.scale(3)
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
//                    historyWorker.setCurrentStatus("Pending")
                    currentStatusSelected("Pending")
                }
            }

            DapRadioButton
            {
                id: buttonSelectionSent
                Layout.fillWidth: true
                nameRadioButton: qsTr("Sent")
                indicatorInnerSize: guiApp.scale(46)
                spaceIndicatorText: guiApp.scale(3)
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
//                    historyWorker.setCurrentStatus("Sent")
                    currentStatusSelected("Sent")
                }
            }

            DapRadioButton
            {
                id: buttonSelectionReceived
                Layout.fillWidth: true
                nameRadioButton: qsTr("Received")
                indicatorInnerSize: guiApp.scale(46)
                spaceIndicatorText: guiApp.scale(3)
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
                    currentStatusSelected("Received")
//                    historyWorker.setCurrentStatus("Received")
                }
            }

            DapRadioButton
            {
                id: buttonSelectionError
                Layout.fillWidth: true
                nameRadioButton: qsTr("Declined")
                indicatorInnerSize: guiApp.scale(46)
                spaceIndicatorText: guiApp.scale(3)
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
                    currentStatusSelected("Declined")
//                    historyWorker.setCurrentStatus("Declined")
                }
            }
        }

        Text {
            Layout.topMargin: guiApp.scale(27)
            Layout.leftMargin: guiApp.scale(16)
            Layout.minimumHeight: guiApp.scale(18)
            Layout.maximumHeight: guiApp.scale(18)
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Period")
        }

        DapCustomComboBox
        {
            id: comboboxRange
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(20)
            Layout.leftMargin: guiApp.scale(15)
            Layout.rightMargin: guiApp.scale(15)
            leftMarginDisplayText: guiApp.scale(10)
            rightMarginIndicator: guiApp.scale(10)
            leftMarginPopupContain: guiApp.scale(10)
            rightMarginPopupContain: guiApp.scale(10)
            popupBorderWidth: 0
            changingRound: true
            isSingleColor: true
            isInnerShadow: false
            isNecessaryToHideCurrentIndex: true
            displayTextPopupColor: currTheme.white

            height: guiApp.scale(40)

            backgroundColorShow: currTheme.secondaryBackground
            backgroundColorNormal: currTheme.secondaryBackground
            background.radius: 4
            model: periodModel

            font: mainFont.dapFont.regular16

            defaultText: qsTr("All time")

            isHighPopup:
            {
                var fullHeight = historyRightPanel.height
                var conteinHeight = delegateHeight * (count - 1)
                return fullHeight - y < height + conteinHeight
            }

            onCurrentDisplayTextChanged:
            {
                currentPeriodSelected(currentText, false)
            }
        }

        Text {
            Layout.topMargin: guiApp.scale(40)
            Layout.leftMargin: guiApp.scale(16)
            Layout.minimumHeight: guiApp.scale(18)
            Layout.maximumHeight: guiApp.scale(18)
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Network")
        }

        DapCustomComboBox
        {
            id: comboboxNetwork
            Layout.fillWidth: true
            Layout.topMargin: guiApp.scale(20)
            Layout.leftMargin: guiApp.scale(15)
            Layout.rightMargin: guiApp.scale(15)
            leftMarginDisplayText: guiApp.scale(10)
            rightMarginIndicator: guiApp.scale(10)
            leftMarginPopupContain: guiApp.scale(10)
            rightMarginPopupContain: guiApp.scale(10)
            popupBorderWidth: 0
            changingRound: true
            isSingleColor: true
            isInnerShadow: false
            isNecessaryToHideCurrentIndex: true
            displayTextPopupColor: currTheme.white

            height: guiApp.scale(40)

            backgroundColorShow: currTheme.secondaryBackground
            backgroundColorNormal: currTheme.secondaryBackground
            background.radius: 4
            model: netListModel

            font: mainFont.dapFont.regular16

            defaultText: qsTr("Networks")

            isHighPopup:
            {
                var fullHeight = historyRightPanel.height
                var conteinHeight = delegateHeight * (count - guiApp.scale(1))
                return fullHeight - y < height + conteinHeight
            }

            onCurrentDisplayTextChanged:
            {
                modelHistory.setNetworkFilter(displayText)
            }
        }

        Component.onDestruction:
        {
            modelHistory.setNetworkFilter("All")
            var data = ["All time", false]
            modelHistory.setCurrentPeriod(data)
            modelHistory.setCurrentStatus("All statuses")
        }

        Item
        {
            id: frameBottom
            Layout.fillWidth: true
            Layout.fillHeight: true
        }
    }
}
