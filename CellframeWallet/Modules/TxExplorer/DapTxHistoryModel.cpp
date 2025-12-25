#include "DapTxHistoryModel.h"

DapTxHistoryModel::DapTxHistoryModel(QObject* parent)
    : DapGenericModel<HistoryItem>(parent)
{
}

void DapTxHistoryModel::mergeHistoryItems(const QList<HistoryItem>& newItems)
{
    // Build map of existing items by tx_hash
    QHash<QString, int> existingKeys;
    for(int i = 0; i < m_items.size(); i++)
    {
        const QString& key = m_items[i].tx_hash;
        if(!key.isEmpty())
        {
            existingKeys[key] = i;
        }
    }

    int addedCount = 0;
    int updatedCount = 0;

    // Process new items
    for(const auto& newItem : newItems)
    {
        if(newItem.tx_hash.isEmpty())
        {
            continue;
        }

        if(existingKeys.contains(newItem.tx_hash))
        {
            // Item exists - check if status changed
            int existingIndex = existingKeys[newItem.tx_hash];
            const HistoryItem& existing = m_items[existingIndex];

            if(existing.status != newItem.status || existing.tx_status != newItem.tx_status)
            {
                // Update existing item
                m_items[existingIndex] = newItem;
                QModelIndex idx = createIndex(existingIndex, 0);
                emit dataChanged(idx, idx);
                updatedCount++;
            }
        }
        else
        {
            // New item - insert at correct sorted position (by date_to_secs descending)
            int insertPos = m_items.size();

            for(int i = 0; i < m_items.size(); i++)
            {
                if(newItem.date_to_secs > m_items[i].date_to_secs)
                {
                    insertPos = i;
                    break;
                }
            }

            beginInsertRows(QModelIndex(), insertPos, insertPos);
            m_items.insert(insertPos, newItem);
            endInsertRows();

            // Update existingKeys indices for items after insertion point
            for(auto it = existingKeys.begin(); it != existingKeys.end(); ++it)
            {
                if(it.value() >= insertPos)
                {
                    it.value()++;
                }
            }
            existingKeys[newItem.tx_hash] = insertPos;
            addedCount++;
        }
    }

    if(addedCount > 0 || updatedCount > 0)
    {
        emit sigSizeChanged(m_items.size());
    }
}
