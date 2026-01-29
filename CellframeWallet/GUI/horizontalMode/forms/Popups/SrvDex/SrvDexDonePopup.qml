import QtQuick
import QtQml
import QtQuick.Controls
import QtQuick.Layouts
import "qrc:/widgets"
import "../../controls"
import "../Transactions"

PopupDoneCreateTX
{
    id: root

    // Additional properties for SrvDex operations
    property string operationType: ""  // "limit", "market", "byHash"
    property string tokenSell: ""
    property string tokenBuy: ""
    property string amountSell: ""
    property string amountBuy: ""

    function hasValue(v)
    {
        return v !== undefined && v !== null && v !== "";
    }

    onShowSignal:
    {
        // First call parent's resetData
        resetData();

        if (!savedData)
            return;

        // Set SrvDex specific data
        operationType = hasValue(savedData.operationType) ? savedData.operationType : ""
        tokenSell     = hasValue(savedData.tokenSell)     ? savedData.tokenSell     : ""
        tokenBuy      = hasValue(savedData.tokenBuy)      ? savedData.tokenBuy      : ""
        amountSell    = hasValue(savedData.amountSell)    ? savedData.amountSell    : ""
        amountBuy     = hasValue(savedData.amountBuy)     ? savedData.amountBuy     : ""

        // Set base popup data
        status        = hasValue(savedData.status)        ? savedData.status        : false
        txHash        = hasValue(savedData.txHash)        ? savedData.txHash        : ""
        isQueue       = hasValue(savedData.isQueue)       ? savedData.isQueue       : false

        // Generate messages based on operation type and status
        if (savedData.status)
        {
            switch (operationType)
            {
                case "market":
                    mainMessage = qsTr("Purchase\nSuccessful!")
                    break
                case "limit":
                    mainMessage = qsTr("Order\nCreated!")
                    break
                case "byHash":
                    mainMessage = qsTr("Order\nPurchased!")
                    break
                case "cancel":
                    mainMessage = qsTr("Order\nCancelled!")
                    break
                case "migrate":
                    mainMessage = qsTr("Order\nMigrated!")
                    break
                case "cancelLegacy":
                    mainMessage = qsTr("Legacy Order\nCancelled!")
                    break
                default:
                    mainMessage = qsTr("Transaction\nSuccessful!")
            }
            secondMessage = qsTr("Hash:\n")
        }
        else
        {
            mainMessage = qsTr("Transaction\nFailed")
            secondMessage = hasValue(savedData.errorMessage) ? savedData.errorMessage + "\n" : ""
        }

        // Override custom icon if provided
        if (hasValue(savedData.customIconSrc))
        {
            customIconSrc = savedData.customIconSrc
        }

        // Override messages if explicitly provided
        if (hasValue(savedData.mainMessage))
        {
            mainMessage = savedData.mainMessage
        }
        if (hasValue(savedData.secondMessage))
        {
            secondMessage = savedData.secondMessage
        }
        if (hasValue(savedData.bottomMessage))
        {
            bottomMessage = savedData.bottomMessage
        }
    }

    onHideSignal:
    {
        // Reset SrvDex specific data
        operationType = ""
        tokenSell = ""
        tokenBuy = ""
        amountSell = ""
        amountBuy = ""
    }
}

