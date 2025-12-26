#ifndef DAPTXHISTORYMODEL_H
#define DAPTXHISTORYMODEL_H

#include "models/generic/DapGenericModel.h"
#include "models/transactionHistory/HistoryItemStruct.h"

/**
 * @brief Specialized model for transaction history
 * 
 * Extends DapGenericModel with history-specific functionality
 * like incremental merge updates that preserve scroll position.
 */
class DapTxHistoryModel : public DapGenericModel<HistoryItem>
{
    Q_OBJECT

public:
    explicit DapTxHistoryModel(QObject* parent = nullptr);

    /**
     * @brief Merge new history items into the model
     * 
     * This method performs incremental updates:
     * - Adds new items at the correct sorted position (by date descending)
     * - Updates existing items if their status changed
     * - Does not reset the model, preserving scroll position
     * 
     * @param newItems List of new history items to merge
     */
    void mergeHistoryItems(const QList<HistoryItem>& newItems);
};

#endif // DAPTXHISTORYMODEL_H
