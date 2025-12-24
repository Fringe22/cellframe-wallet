/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_COMMAND_HISTORY_MODEL_H
#define DAP_COMMAND_HISTORY_MODEL_H

#include <QAbstractListModel>
#include <QTimer>
#include <QString>
#include <QDateTime>
#include <QVariantMap>
#include <QJsonObject>

/**
 * @brief QML Model for command execution history
 * 
 * This model provides data from CommandHistoryService to QML.
 * It auto-refreshes periodically and emits signals when data changes.
 * 
 * Usage in QML:
 * @code
 * ListView {
 *     model: commandHistoryModel
 *     delegate: Item {
 *         Text { text: model.timestamp + " - " + model.commandName }
 *     }
 * }
 * @endcode
 */
class DapCommandHistoryModel : public QAbstractListModel
{
    Q_OBJECT
    
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
    Q_PROPERTY(bool autoRefresh READ autoRefresh WRITE setAutoRefresh NOTIFY autoRefreshChanged)
    Q_PROPERTY(int refreshInterval READ refreshInterval WRITE setRefreshInterval NOTIFY refreshIntervalChanged)

public:
    /**
     * @brief Role names for QML data binding
     */
    enum Roles {
        // Basic identification
        RequestIdRole = Qt::UserRole + 1,
        CommandNameRole,
        TimestampRole,
        
        // Status
        SuccessRole,
        ErrorMessageRole,
        
        // Timing
        DurationMsRole,
        StartTimeRole,
        EndTimeRole,
        
        // Session info
        SessionIdRole,
        SessionSourceRole,
        SessionDisplayNameRole,
        
        // Context
        WalletNameRole,
        NetworkRole,
        
        // Full JSON for detail popup
        FullJsonRole,
        
        // Display-friendly formatted values
        FormattedTimeRole,      // e.g., "14:35:22"
        FormattedDateRole,      // e.g., "2025-01-15"
        StatusTextRole,         // "Success" or error message
        StatusColorRole         // Color for status display
    };
    Q_ENUM(Roles)

    /**
     * @brief Get global singleton instance
     */
    static DapCommandHistoryModel* instance();

    explicit DapCommandHistoryModel(QObject* parent = nullptr);
    ~DapCommandHistoryModel();

    // QAbstractListModel interface
    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    // Properties
    bool autoRefresh() const { return m_autoRefresh; }
    void setAutoRefresh(bool enabled);
    
    int refreshInterval() const { return m_refreshInterval; }
    void setRefreshInterval(int ms);

public slots:
    /**
     * @brief Force refresh data from CommandHistoryService
     */
    Q_INVOKABLE void refresh();
    
    /**
     * @brief Get full entry data as JSON string for detail popup
     * @param index Row index
     * @return JSON string with all entry data
     */
    Q_INVOKABLE QString getEntryJson(int index) const;
    
    /**
     * @brief Get entry data as QVariantMap
     * @param index Row index
     * @return QVariantMap with all entry data
     */
    Q_INVOKABLE QVariantMap getEntry(int index) const;
    
    /**
     * @brief Clear all history entries
     */
    Q_INVOKABLE void clear();
    
    /**
     * @brief Get entries filtered by command name
     * @param commandName Command to filter by
     * @return List of matching entries as QVariantList
     */
    Q_INVOKABLE QVariantList filterByCommand(const QString& commandName) const;
    
    /**
     * @brief Get entries filtered by session
     * @param sessionId Session ID to filter by
     * @return List of matching entries as QVariantList
     */
    Q_INVOKABLE QVariantList filterBySession(const QString& sessionId) const;

signals:
    void countChanged();
    void autoRefreshChanged();
    void refreshIntervalChanged();
    void historyUpdated();

private slots:
    void onRefreshTimer();
    void onHistoryChanged();

private:
    // Cached data from CommandHistoryService
    struct CachedEntry {
        QString requestId;
        QString commandName;
        QDateTime startTime;
        QDateTime endTime;
        bool success;
        QString errorMessage;
        qint64 durationMs;
        QString sessionId;
        QString sessionSource;
        QString sessionDisplayName;
        QString walletName;
        QString network;
        QVariantMap fullData;
    };
    
    QList<CachedEntry> m_entries;
    QTimer* m_refreshTimer;
    bool m_autoRefresh;
    int m_refreshInterval;
    
    void syncFromService();
    QString formatTime(const QDateTime& dt) const;
    QString formatDate(const QDateTime& dt) const;
    QString getStatusColor(bool success) const;
};

#endif // DAP_COMMAND_HISTORY_MODEL_H

