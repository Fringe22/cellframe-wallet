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
            Layout.minimumHeight: 35 * guiApp.scaleFactor
            Layout.maximumHeight: 35 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Status")
        }

        ColumnLayout
        {
//            Layout.margins: 3
            Layout.leftMargin: 3 * guiApp.scaleFactor
            Layout.topMargin: 5 * guiApp.scaleFactor
            spacing: 6 * guiApp.scaleFactor

            DapRadioButton
            {
                id: buttonSelectionAllStatuses
                Layout.fillWidth: true
                nameRadioButton: qsTr("All statuses")
                checked: true
                indicatorInnerSize: 46 * guiApp.scaleFactor
                spaceIndicatorText: 3 * guiApp.scaleFactor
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
                indicatorInnerSize: 46 * guiApp.scaleFactor
                spaceIndicatorText: 3 * guiApp.scaleFactor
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
                indicatorInnerSize: 46 * guiApp.scaleFactor
                spaceIndicatorText: 3 * guiApp.scaleFactor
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
                indicatorInnerSize: 46 * guiApp.scaleFactor
                spaceIndicatorText: 3 * guiApp.scaleFactor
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
                indicatorInnerSize: 46 * guiApp.scaleFactor
                spaceIndicatorText: 3 * guiApp.scaleFactor
                fontRadioButton: mainFont.dapFont.regular16
                implicitHeight: indicatorInnerSize
                onClicked: {
                    currentStatusSelected("Declined")
//                    historyWorker.setCurrentStatus("Declined")
                }
            }
        }

        Text {
            Layout.topMargin: 27 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 18 * guiApp.scaleFactor
            Layout.maximumHeight: 18 * guiApp.scaleFactor
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Period")
        }

        DapCustomComboBox
        {
            id: comboboxRange
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 15 * guiApp.scaleFactor
            Layout.rightMargin: 15 * guiApp.scaleFactor
            leftMarginDisplayText: 10 * guiApp.scaleFactor
            rightMarginIndicator: 10 * guiApp.scaleFactor
            leftMarginPopupContain: 10 * guiApp.scaleFactor
            rightMarginPopupContain: 10 * guiApp.scaleFactor
            popupBorderWidth: 0
            changingRound: true
            isSingleColor: true
            isInnerShadow: false
            isNecessaryToHideCurrentIndex: true
            displayTextPopupColor: currTheme.white

            height: 40 * guiApp.scaleFactor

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
            Layout.topMargin: 40 * guiApp.scaleFactor
            Layout.leftMargin: 16 * guiApp.scaleFactor
            Layout.minimumHeight: 18 * guiApp.scaleFactor
            Layout.maximumHeight: 18 * guiApp.scaleFactor
            verticalAlignment: Text.AlignVCenter
            font: mainFont.dapFont.bold14
            color: currTheme.white
            text: qsTr("Network")
        }

        DapCustomComboBox
        {
            id: comboboxNetwork
            Layout.fillWidth: true
            Layout.topMargin: 20 * guiApp.scaleFactor
            Layout.leftMargin: 15 * guiApp.scaleFactor
            Layout.rightMargin: 15 * guiApp.scaleFactor
            leftMarginDisplayText: 10 * guiApp.scaleFactor
            rightMarginIndicator: 10 * guiApp.scaleFactor
            leftMarginPopupContain: 10 * guiApp.scaleFactor
            rightMarginPopupContain: 10 * guiApp.scaleFactor
            popupBorderWidth: 0
            changingRound: true
            isSingleColor: true
            isInnerShadow: false
            isNecessaryToHideCurrentIndex: true
            displayTextPopupColor: currTheme.white

            height: 40 * guiApp.scaleFactor

            backgroundColorShow: currTheme.secondaryBackground
            backgroundColorNormal: currTheme.secondaryBackground
            background.radius: 4
            model: netListModel

            font: mainFont.dapFont.regular16

            defaultText: qsTr("Networks")

            isHighPopup:
            {
                var fullHeight = historyRightPanel.height
                var conteinHeight = delegateHeight * (count - 1 * guiApp.scaleFactor)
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
