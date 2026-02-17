/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "DapCommandHistoryModel.h"
#include "handlers/Core/CommandHistoryService.h"

#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDebug>

#define LOG_TAG "[DapCommandHistoryModel]"

DapCommandHistoryModel* DapCommandHistoryModel::instance()
{
    static DapCommandHistoryModel model;
    return &model;
}

DapCommandHistoryModel::DapCommandHistoryModel(QObject* parent)
    : QAbstractListModel(parent)
    , m_refreshTimer(new QTimer(this))
    , m_autoRefresh(true)
    , m_refreshInterval(1000) // 1 second default
{
    // Connect to service signals
    connect(CommandExecution::CommandHistoryService::instance(), 
            &CommandExecution::CommandHistoryService::entryAdded,
            this, &DapCommandHistoryModel::onHistoryChanged);
    connect(CommandExecution::CommandHistoryService::instance(), 
            &CommandExecution::CommandHistoryService::entryCompleted,
            this, [this](const QString&, bool) { onHistoryChanged(); });
    connect(CommandExecution::CommandHistoryService::instance(), 
            &CommandExecution::CommandHistoryService::historyCleared,
            this, &DapCommandHistoryModel::onHistoryChanged);
    
    // Setup refresh timer
    connect(m_refreshTimer, &QTimer::timeout, this, &DapCommandHistoryModel::onRefreshTimer);
    m_refreshTimer->setInterval(m_refreshInterval);
    
    if (m_autoRefresh) {
        m_refreshTimer->start();
    }
    
    // Initial sync
    syncFromService();
    
    qInfo() << LOG_TAG << "Initialized with auto-refresh:" << m_autoRefresh 
            << "interval:" << m_refreshInterval << "ms";
}

DapCommandHistoryModel::~DapCommandHistoryModel()
{
    m_refreshTimer->stop();
}

int DapCommandHistoryModel::rowCount(const QModelIndex& parent) const
{
    if (parent.isValid())
        return 0;
    return m_entries.size();
}

QVariant DapCommandHistoryModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_entries.size())
        return QVariant();
    
    const CachedEntry& entry = m_entries.at(index.row());
    
    switch (role) {
    case RequestIdRole:
        return entry.requestId;
    case CommandNameRole:
        return entry.commandName;
    case TimestampRole:
        return entry.startTime;
    case SuccessRole:
        return entry.success;
    case ErrorMessageRole:
        return entry.errorMessage;
    case DurationMsRole:
        return entry.durationMs;
    case StartTimeRole:
        return entry.startTime;
    case EndTimeRole:
        return entry.endTime;
    case SessionIdRole:
        return entry.sessionId;
    case SessionSourceRole:
        return entry.sessionSource;
    case SessionDisplayNameRole:
        return entry.sessionDisplayName;
    case WalletNameRole:
        return entry.walletName;
    case NetworkRole:
        return entry.network;
    case FullJsonRole:
        return QJsonDocument(QJsonObject::fromVariantMap(entry.fullData)).toJson(QJsonDocument::Indented);
    case FormattedTimeRole:
        return formatTime(entry.startTime);
    case FormattedDateRole:
        return formatDate(entry.startTime);
    case StatusTextRole:
        return entry.success ? "Success" : (entry.errorMessage.isEmpty() ? "Pending" : entry.errorMessage);
    case StatusColorRole:
        return getStatusColor(entry.success);
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> DapCommandHistoryModel::roleNames() const
{
    return {
        { RequestIdRole, "requestId" },
        { CommandNameRole, "commandName" },
        { TimestampRole, "timestamp" },
        { SuccessRole, "success" },
        { ErrorMessageRole, "errorMessage" },
        { DurationMsRole, "durationMs" },
        { StartTimeRole, "startTime" },
        { EndTimeRole, "endTime" },
        { SessionIdRole, "sessionId" },
        { SessionSourceRole, "sessionSource" },
        { SessionDisplayNameRole, "sessionDisplayName" },
        { WalletNameRole, "walletName" },
        { NetworkRole, "network" },
        { FullJsonRole, "fullJson" },
        { FormattedTimeRole, "formattedTime" },
        { FormattedDateRole, "formattedDate" },
        { StatusTextRole, "statusText" },
        { StatusColorRole, "statusColor" }
    };
}

void DapCommandHistoryModel::setAutoRefresh(bool enabled)
{
    if (m_autoRefresh == enabled)
        return;
    
    m_autoRefresh = enabled;
    
    if (m_autoRefresh) {
        m_refreshTimer->start();
    } else {
        m_refreshTimer->stop();
    }
    
    emit autoRefreshChanged();
}

void DapCommandHistoryModel::setRefreshInterval(int ms)
{
    if (m_refreshInterval == ms)
        return;
    
    m_refreshInterval = ms;
    m_refreshTimer->setInterval(ms);
    emit refreshIntervalChanged();
}

void DapCommandHistoryModel::refresh()
{
    syncFromService();
}

QString DapCommandHistoryModel::getEntryJson(int index) const
{
    if (index < 0 || index >= m_entries.size())
        return "{}";
    
    return QJsonDocument(QJsonObject::fromVariantMap(m_entries.at(index).fullData))
           .toJson(QJsonDocument::Indented);
}

QVariantMap DapCommandHistoryModel::getEntry(int index) const
{
    if (index < 0 || index >= m_entries.size())
        return QVariantMap();
    
    return m_entries.at(index).fullData;
}

void DapCommandHistoryModel::clear()
{
    CommandExecution::CommandHistoryService::instance()->clear();
    syncFromService();
}

QVariantList DapCommandHistoryModel::filterByCommand(const QString& commandName) const
{
    QVariantList result;
    for (const auto& entry : m_entries) {
        if (entry.commandName == commandName) {
            result.append(entry.fullData);
        }
    }
    return result;
}

QVariantList DapCommandHistoryModel::filterBySession(const QString& sessionId) const
{
    QVariantList result;
    for (const auto& entry : m_entries) {
        if (entry.sessionId == sessionId) {
            result.append(entry.fullData);
        }
    }
    return result;
}

void DapCommandHistoryModel::onRefreshTimer()
{
    syncFromService();
}

void DapCommandHistoryModel::onHistoryChanged()
{
    syncFromService();
}

void DapCommandHistoryModel::syncFromService()
{
    auto* service = CommandExecution::CommandHistoryService::instance();
    QList<CommandExecution::CommandHistoryEntry> history = service->getHistory();
    
    // Check if data actually changed
    if (history.size() == m_entries.size()) {
        bool same = true;
        for (int i = 0; i < history.size() && same; ++i) {
            if (history[i].requestId != m_entries[i].requestId ||
                QDateTime::fromMSecsSinceEpoch(history[i].timestampEnd) != m_entries[i].endTime) {
                same = false;
            }
        }
        if (same) return; // No changes
    }
    
    beginResetModel();
    m_entries.clear();
    
    // History is newest-first, so iterate in reverse for oldest-first display
    // Or keep as-is for newest-first (typical for logs)
    for (const auto& historyEntry : history) {
        CachedEntry entry;
        entry.requestId = historyEntry.requestId;
        entry.commandName = historyEntry.commandName;
        entry.startTime = QDateTime::fromMSecsSinceEpoch(historyEntry.timestampStart);
        entry.endTime = QDateTime::fromMSecsSinceEpoch(historyEntry.timestampEnd);
        entry.success = historyEntry.success;
        entry.errorMessage = historyEntry.errorMessage;
        entry.durationMs = historyEntry.durationMs;
        
        // Session data
        entry.sessionId = historyEntry.sessionId;
        entry.sessionSource = historyEntry.sessionSource;
        entry.sessionDisplayName = historyEntry.sessionDisplayName;
        
        // Context data
        entry.walletName = historyEntry.walletAddress;
        entry.network = historyEntry.network;
        
        entry.fullData = historyEntry.toVariantMap();
        
        m_entries.append(entry);
    }
    
    endResetModel();
    
    emit countChanged();
    emit historyUpdated();
}

QString DapCommandHistoryModel::formatTime(const QDateTime& dt) const
{
    if (!dt.isValid())
        return "-";
    return dt.toString("hh:mm:ss");
}

QString DapCommandHistoryModel::formatDate(const QDateTime& dt) const
{
    if (!dt.isValid())
        return "-";
    return dt.toString("yyyy-MM-dd");
}

QString DapCommandHistoryModel::getStatusColor(bool success) const
{
    // Return color names that can be used in QML
    // These should match theme colors
    if (success) {
        return "#4CAF50"; // Green
    } else {
        return "#F44336"; // Red
    }
}

