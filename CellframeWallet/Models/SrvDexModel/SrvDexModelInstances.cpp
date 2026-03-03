#include "generic/DapGenericModel.h"
#include "generic/DapGenericModelImpl.h"
#include "SrvDexPairItem.h"
#include "SrvDexOrderItem.h"
#include "SrvDexCandleItem.h"
#include "SrvDexStatsItem.h"
#include "SrvDexTradeHistoryItem.h"
#include "SrvDexOrderHistoryItem.h"
#include "SrvXchangeOrderItem.h"

// Explicit template instantiations for SrvDex model types
// Note: SrvDexTradeItem is NOT included - it's used internally with QHash, not DapGenericModel

template class DapGenericModel<SrvDexPairItem>;
template class DapGenericBridge<SrvDexPairItem>;

template class DapGenericModel<SrvDexOrderItem>;
template class DapGenericBridge<SrvDexOrderItem>;

template class DapGenericModel<SrvDexOrderBookItem>;
template class DapGenericBridge<SrvDexOrderBookItem>;

template class DapGenericModel<SrvDexCandleItem>;
template class DapGenericBridge<SrvDexCandleItem>;

template class DapGenericModel<SrvDexPriceItem>;
template class DapGenericBridge<SrvDexPriceItem>;

template class DapGenericModel<SrvDexStatsItem>;
template class DapGenericBridge<SrvDexStatsItem>;

template class DapGenericModel<SrvDexSlippageResult>;
template class DapGenericBridge<SrvDexSlippageResult>;

template class DapGenericModel<SrvDexTradeHistoryItem>;
template class DapGenericBridge<SrvDexTradeHistoryItem>;

template class DapGenericModel<SrvDexOrderHistoryItem>;
template class DapGenericBridge<SrvDexOrderHistoryItem>;

template class DapGenericModel<SrvXchangeOrderItem>;
template class DapGenericBridge<SrvXchangeOrderItem>;












