#ifndef SRVDEXTRADEITEM_H
#define SRVDEXTRADEITEM_H

#include <QString>
#include <QMetaType>

/**
 * @brief SrvDex trade item structure for raw trade data
 * 
 * Used internally in QHash<txHash, SrvDexTradeItem> for fast O(1) lookup.
 * Not used with DapGenericModel - no QML binding needed.
 * 
 * API response format (-mode trades):
 * {
 *   "ts": 1765196496,
 *   "ts_str": "Mon, 08 Dec 2025 19:21:36 +0700",
 *   "price": 100.0,
 *   "base": 5.0,
 *   "quote": 500.0,
 *   "tx_hash": "0xF50849F47001CF87...",
 *   "prev_tail": "0x67C5712B179CF285...",
 *   "type": "market"
 * }
 */
struct SrvDexTradeItem
{
    qint64 ts = 0;           // Unix timestamp
    QString tsStr;           // "Mon, 08 Dec 2025 19:21:36 +0700"
    double price = 0.0;      // Trade price (numeric)
    QString priceStr;        // Trade price (original string from JSON for Dap::Coin)
    double base = 0.0;       // Volume in base token (CELL)
    double quote = 0.0;      // Volume in quote token (tCELL)
    QString txHash;          // Transaction hash (key for QHash)
    QString prevTail;        // Previous tx hash
    QString type;            // "market" / "targeted"

    bool operator==(const SrvDexTradeItem &other) const
    {
        return txHash == other.txHash;
    }
};

Q_DECLARE_METATYPE(SrvDexTradeItem)

#endif // SRVDEXTRADEITEM_H





