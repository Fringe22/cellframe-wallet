#include "DapCommonDexMethods.h"
#include "DapCoin.h"

bool DapCommonDexMethods::isCorrectAmount(const QString& value)
{
    Dap::Coin amount(value.toStdString());
    Dap::Coin minAmount("0.0001");
    Dap::Coin nullAmount("0.0");
    if(amount < minAmount && amount > nullAmount)
    {
        return false;
    }
    return true;
}
