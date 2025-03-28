import QtQuick 2.12
import QtQml 2.12

QtObject {

    function updateWalletModel()
    {
        var currentWallet = walletModule.currentWalletName
        var currentWalletStatus = walletModule.getWalletStatus(currentWallet)
        if(currentWallet !== "" && walletModelList.count)
        {
            if(currentWalletStatus === "non-Active")
            {
                walletsPage.state = "WALLETPROTECTED"
            }
            else
            {
                walletsPage.state = "WALLETSHOW"
            }
        }
        else
        {
            walletsPage.state = "WALLETDEFAULT"
        }
    }

    // function updateScreen()
    // {
    //     // top panel
    //     // If there are no wallets, then remove the top panel
    //     dashboardTopPanel.layout.visible = walletModelList.count

    //     // If there are no wallets or the data has not loaded.
    //     dashboardScreen.walletDefaultFrame.visible = ((walletModelList.count || !walletModelList.get(walletModule.currentWalletIndex).isLoad) &&
    //                                         walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active")

    //     dashboardScreen.walletShowFrame.visible = (walletModelList.count && (walletModelList.get(walletModule.currentWalletIndex).isLoad ||
    //                                                 walletModelList.get(walletModule.currentWalletIndex).statusProtected === "non-Active"))

    //     dashboardScreen.walletCreateFrame.visible = (state === "WALLETCREATE" &&  !walletModelList.count)

    //     if(dashboardScreen.walletShowFrame.visible)
    //         dashboardScreen.walletShowFrame.listViewWallet.visible = walletModelList.get(walletModule.currentWalletIndex).statusProtected !== "non-Active"
    // }

    function testAmount(balance, amount)
    {
        balance = clearZeros(balance)
        amount = clearZeros(amount)

        var balanceArray = balance.split('.')
        var amountArray = amount.split('.')

        if (balanceArray.length < 1 || amountArray.length < 1)
            return false

        if (compareStringNumbers1(balanceArray[0], amountArray[0]) > 0)
            return true

        if (compareStringNumbers1(balanceArray[0], amountArray[0]) < 0)
            return false

        if (amountArray.length < 2)
            return true

        if (balanceArray.length < 2)
            return false

        if (compareStringNumbers2(balanceArray[1], amountArray[1]) > 0)
            return true

        if (compareStringNumbers2(balanceArray[1], amountArray[1]) < 0)
            return false

        return true
    }

    function clearZeros(str)
    {
//        print("clearZeros", str)

        var i = 0;
        while (i < str.length)
        {
            if (str[i] !== '0')
                break
            ++i
        }
        str = str.slice(i, str.length)

        if (str.indexOf('.') === -1)
            return str

        i = str.length-1
        while (i >= 0)
        {
            if (str[i] !== '0')
                break
            --i
        }
        str = str.slice(0, i+1)

        return str
    }

    function compareStringNumbers1(str1, str2)
    {
        if (str1 === str2)
            return 0

        if (str1.length < str2.length)
            return -1

        if (str1.length > str2.length)
            return 1

        if (str1 < str2)
            return -1

        if (str1 > str2)
            return 1

        return 0
    }

    function compareStringNumbers2(str1, str2)
    {
        if (str1 === str2)
            return 0

        var size = str1.length

        if (str1.length > str2.length)
            size = str2.length

        for (var i = 0; i < size; ++i)
        {
            if (str1[i] < str2[i])
                return -1
            if (str1[i] > str2[i])
                return 1
        }

        if (str1.length < str2.length)
            return -1

        if (str1.length > str2.length)
            return 1

        return 0
    }

    function toDatoshi(str)
    {
        print("toDatoshi", str)

        var dotIndex = str.indexOf('.')

        if (dotIndex === -1)
        {
            str += "000000000000000000"
//            str += "000000000"
        }
        else
        {
            var shift = 19 - str.length + dotIndex
//            var shift = 10 - str.length + dotIndex

            str += "0".repeat(shift)

            str = str.slice(0, dotIndex) + str.slice(dotIndex+1, str.length)
        }

        var i = 0;
        while (i < str.length)
        {
            if (str[i] !== '0')
                break
            ++i
        }
        str = str.slice(i, str.length)

        return str
    }

    function initNetworks()
    {
    }
}
