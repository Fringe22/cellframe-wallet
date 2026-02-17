import QtQuick 2.15
import QtQuick.Layouts 1.15
import "qrc:/widgets"

Item
{
    id: root

    // Fee properties (all values pre-calculated)
    property string networkFee: ""
    property string networkFeeToken: ""
    property string validatorFee: ""
    property string validatorFeeToken: ""
    property string serviceFee: ""
    property string serviceFeeToken: ""

    property bool expanded: false

    onVisibleChanged:
    {
        if (!visible)
            expanded = false
    }

    implicitWidth: parent ? parent.width : 468 * pt
    implicitHeight: expanded ? (24 * pt + 8 * pt + detailsColumn.height) : 24 * pt

    // Normalize number for coinCalculator (add .0 if missing)
    function normalizeNumber(str)
    {
        if (!str || str === "") return "0.0"
        if (str.indexOf(".") === -1) return str + ".0"
        return str
    }

    // Total fee calculation (sum of all fees, serviceFee only if not empty)
    readonly property string totalFee: {
        var sum = normalizeNumber(root.networkFee || "0")
        sum = coinCalculator.add(sum, normalizeNumber(root.validatorFee || "0"))
        if (root.serviceFee && root.serviceFee !== "")
            sum = coinCalculator.add(sum, normalizeNumber(root.serviceFee))
        return sum
    }

    readonly property string totalFeeToken: root.networkFeeToken || ""

    // Main row (24px height, font 15px)
    RowLayout
    {
        id: mainRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 24 * pt
        spacing: 4 * pt

        Text
        {
            text: qsTr("Total fee")
            font: mainFont.dapFont.semiBold15
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
        }

        Item { Layout.fillWidth: true }

        DapBigText
        {
            Layout.preferredWidth: textElement.implicitWidth
            Layout.maximumWidth: 150 * pt
            Layout.preferredHeight: 24 * pt
            textElement.horizontalAlignment: Text.AlignRight
            fullText: root.normalizeNumber(root.totalFee)
            textFont: mainFont.dapFont.semiBold15
            textColor: currTheme.white
        }

        Text
        {
            text: root.totalFeeToken
            font: mainFont.dapFont.semiBold15
            color: currTheme.gray
            Layout.alignment: Qt.AlignVCenter
        }

        // Expand/collapse arrow (12x12)
        Item
        {
            width: 12 * pt
            height: 12 * pt
            Layout.alignment: Qt.AlignVCenter

            Image
            {
                anchors.centerIn: parent
                width: 12 * pt
                height: 12 * pt
                source: "qrc:/otherQrc/otherQrc/gui_icons/arrow_up_icon.svg"
                rotation: root.expanded ? 0 : 180

                Behavior on rotation {
                    NumberAnimation { duration: 150 }
                }
            }

            MouseArea
            {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.expanded = !root.expanded
            }
        }
    }

    // Details column (expanded state)
    Column
    {
        id: detailsColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: mainRow.bottom
        anchors.topMargin: 8 * pt
        spacing: 4 * pt
        visible: root.expanded

        // Network Fee row
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt

            Text
            {
                text: qsTr("Network Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: root.normalizeNumber(root.networkFee)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.networkFeeToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Service Fee row (hidden when serviceFee is empty or zero)
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt
            visible: root.serviceFee && root.serviceFee !== "" && root.serviceFee !== "0" && root.serviceFee !== "0.0"

            Text
            {
                text: qsTr("Service Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: "≤ " + root.normalizeNumber(root.serviceFee)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.serviceFeeToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }

        // Validator Fee row
        RowLayout
        {
            width: parent.width
            height: 16 * pt
            spacing: 8 * pt

            Text
            {
                text: qsTr("Validator Fee")
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }

            DapBigText
            {
                Layout.fillWidth: true
                Layout.preferredHeight: 16 * pt
                textElement.horizontalAlignment: Text.AlignRight
                fullText: root.normalizeNumber(root.validatorFee)
                textFont: mainFont.dapFont.semiBold12
                textColor: currTheme.white
            }

            Text
            {
                text: root.validatorFeeToken
                font: mainFont.dapFont.semiBold12
                color: currTheme.gray
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // Click on whole component to expand/collapse
    MouseArea
    {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.PointingHandCursor
        onClicked: root.expanded = !root.expanded
    }
}

