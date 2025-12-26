#pragma once

#include <QObject>
#include <QList>
#include <QString>
#include <QVariant>
#include <QHash>

#include "models/transactionHistory/HistoryItemStruct.h"

/**
 * @brief Mock class for DapTxHistoryModel testing
 * 
 * Provides isolated testing of model operations.
 * Tracks method calls and allows verification.
 */
class MockTxHistoryModel : public QObject
{
    Q_OBJECT

public:
    explicit MockTxHistoryModel(QObject* parent = nullptr)
        : QObject(parent)
    {
        reset();
    }

    // ==================== Model Operations ====================

    int rowCount() const
    {
        return m_items.size();
    }

    int size() const
    {
        return m_items.size();
    }

    bool isEmpty() const
    {
        return m_items.isEmpty();
    }

    void clear()
    {
        m_items.clear();
        m_clearCalled = true;
        m_callCount++;
        emit sigSizeChanged(0);
    }

    bool updateModel(const QList<HistoryItem>& newItems)
    {
        m_items = newItems;
        m_updateModelCalled = true;
        m_lastUpdateItems = newItems;
        m_callCount++;
        emit sigSizeChanged(m_items.size());
        return true;
    }

    void mergeHistoryItems(const QList<HistoryItem>& newItems)
    {
        m_mergeHistoryItemsCalled = true;
        m_lastMergeItems = newItems;
        m_callCount++;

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
                    emit dataChanged(existingIndex);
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

                m_items.insert(insertPos, newItem);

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

        m_lastAddedCount = addedCount;
        m_lastUpdatedCount = updatedCount;
    }

    const HistoryItem& at(int index) const
    {
        return m_items.at(index);
    }

    HistoryItem value(int index) const
    {
        if(index >= 0 && index < m_items.size())
        {
            return m_items.at(index);
        }
        return HistoryItem();
    }

    // ==================== Verification Methods ====================

    bool wasClearCalled() const { return m_clearCalled; }
    bool wasUpdateModelCalled() const { return m_updateModelCalled; }
    bool wasMergeHistoryItemsCalled() const { return m_mergeHistoryItemsCalled; }

    int callCount() const { return m_callCount; }

    QList<HistoryItem> lastUpdateItems() const { return m_lastUpdateItems; }
    QList<HistoryItem> lastMergeItems() const { return m_lastMergeItems; }
    int lastAddedCount() const { return m_lastAddedCount; }
    int lastUpdatedCount() const { return m_lastUpdatedCount; }

    const QList<HistoryItem>& getItems() const { return m_items; }

    // ==================== Reset ====================

    void reset()
    {
        m_items.clear();
        m_clearCalled = false;
        m_updateModelCalled = false;
        m_mergeHistoryItemsCalled = false;
        m_callCount = 0;
        m_lastUpdateItems.clear();
        m_lastMergeItems.clear();
        m_lastAddedCount = 0;
        m_lastUpdatedCount = 0;
    }

    // ==================== Test Data Helpers ====================

    static HistoryItem createTestItem(const QString& txHash, qint64 dateSecs,
                                       const QString& status = "confirmed",
                                       const QString& value = "100.0",
                                       const QString& network = "Backbone")
    {
        HistoryItem item;
        item.tx_hash = txHash;
        item.date_to_secs = dateSecs;
        item.status = status;
        item.value = value;
        item.network = network;
        item.token = "CELL";
        item.direction = "out";
        return item;
    }

    static QList<HistoryItem> createTestItems(int count, qint64 startDate = 1700000000)
    {
        QList<HistoryItem> items;
        for(int i = 0; i < count; i++)
        {
            // Use startDate in tx_hash to ensure uniqueness across different batches
            items.append(createTestItem(
                QString("tx_hash_%1_%2").arg(startDate).arg(i),
                startDate - i * 3600,  // 1 hour apart
                "confirmed",
                QString::number(100 + i)
            ));
        }
        return items;
    }

signals:
    void sigSizeChanged(int newSize);
    void dataChanged(int index);

private:
    QList<HistoryItem> m_items;

    bool m_clearCalled = false;
    bool m_updateModelCalled = false;
    bool m_mergeHistoryItemsCalled = false;
    int m_callCount = 0;

    QList<HistoryItem> m_lastUpdateItems;
    QList<HistoryItem> m_lastMergeItems;
    int m_lastAddedCount = 0;
    int m_lastUpdatedCount = 0;
};

