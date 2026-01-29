#ifndef SRVDEXMODELS_H
#define SRVDEXMODELS_H

#include "generic/DapGenericModel.h"
#include "SrvDexPairItem.h"
#include "SrvDexOrderItem.h"
#include "SrvDexCandleItem.h"
#include "SrvDexStatsItem.h"
#include "SrvDexTradeHistoryItem.h"
#include "SrvDexOrderHistoryItem.h"
#include "SrvXchangeOrderItem.h"

/**
 * @brief Type aliases for SrvDex models
 * Note: SrvDexTradeItem is used with QHash internally, not with DapGenericModel
 */

using SrvDexPairModel = DapGenericModel<SrvDexPairItem>;
using SrvDexOrderModel = DapGenericModel<SrvDexOrderItem>;
using SrvDexOrderBookModel = DapGenericModel<SrvDexOrderBookItem>;
using SrvDexCandleModel = DapGenericModel<SrvDexCandleItem>;
using SrvDexPriceModel = DapGenericModel<SrvDexPriceItem>;
using SrvDexStatsModel = DapGenericModel<SrvDexStatsItem>;
using SrvDexSlippageModel = DapGenericModel<SrvDexSlippageResult>;
using SrvDexTradeHistoryModel = DapGenericModel<SrvDexTradeHistoryItem>;
using SrvDexOrderHistoryModel = DapGenericModel<SrvDexOrderHistoryItem>;
using SrvXchangeOrderModel = DapGenericModel<SrvXchangeOrderItem>;

#endif // SRVDEXMODELS_H












