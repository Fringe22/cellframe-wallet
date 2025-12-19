#include "DapHistoryProxyModel.h"
#include "models/transactionHistory/HistoryItemStruct.h"
#include "models/generic/DapGenericModel.h"
#include <QTimer>

DapHistoryProxyModel::DapHistoryProxyModel(QObject *parent)
    : QSortFilterProxyModel{parent}
{
    // Initialize days set for default period
    initializeDaysSet();

    connect(this, &QSortFilterProxyModel::sourceModelChanged, this, [this]()
            {
        if (sourceModel()) {
            connect(sourceModel(), &QAbstractItemModel::modelAboutToBeReset,
                    this, &DapHistoryProxyModel::resetCountOnModelReset);
            connect(sourceModel(), &QAbstractItemModel::rowsInserted,
                    this, [this]() { m_passInitialized = false; });
            connect(sourceModel(), &QAbstractItemModel::rowsRemoved,
                    this, [this]() { m_passInitialized = false; });
            connect(sourceModel(), &QAbstractItemModel::dataChanged,
                    this, [this]() { m_passInitialized = false; });
        }
        m_passInitialized = false;
        scheduleCountUpdate(); });

    // Recalculate count after structural changes
    // Keep only necessary hooks; final count published at end of pass
    connect(this, &QSortFilterProxyModel::rowsInserted, this, [this](const QModelIndex &, int, int)
            { 
        m_passInitialized = false;
        scheduleCountUpdate(); });
    connect(this, &QSortFilterProxyModel::rowsRemoved, this, [this](const QModelIndex &, int, int)
            { 
        m_passInitialized = false;
        scheduleCountUpdate(); });
}

bool DapHistoryProxyModel::filterAcceptsRow(int source_row, const QModelIndex &source_parent) const
{
    Q_UNUSED(source_parent)

    // Initialize per-pass state once per filtering pass, not tied to source_row index
    if (!m_passInitialized)
    {
        m_acceptedInPass = 0;
        m_tmpDataLastActions.clear();
        // Initialize days set for period filtering (non-range)
        auto self = const_cast<DapHistoryProxyModel *>(this);
        self->initializeDaysSet();
        m_passInitialized = true;
        // Start a new pass id to guard async updates
        ++self->m_passId;
    }

    const DapGenericModel<HistoryItem> *model = static_cast<DapGenericModel<HistoryItem> *>(sourceModel());
    if (!model)
    {
        return true;
    }

    bool fastMode = (m_networkFilter == "All" && m_currentPeriod == ALL_DAY_TEXT && !m_isLastActions && m_currentStatus == "All statuses" && m_filterString.isEmpty());

    if (fastMode)
    {
        // Accept immediately and maintain counts without heavy checks
        ++m_acceptedInPass;
        if (source_row == model->size() - 1)
        {
            auto self = const_cast<DapHistoryProxyModel *>(this);
            const quint64 currentPass = self->m_passId;
            self->m_count = m_acceptedInPass;
            self->tryCountChanged();
            QTimer::singleShot(0, self, [self, currentPass]()
                               {
                if (currentPass != self->m_passId)
                    return;
                self->m_count = self->rowCount();
                self->tryCountChanged(); });
        }
        return true;
    }

    HistoryItem item = model->getItem(source_row);
    bool isNetwork = false;
    bool isPeriod = false;
    bool isLast = false;
    bool isStatus = false;
    bool isFilter = false;

    if (m_networkFilter == "All" || item.network == m_networkFilter)
    {
        isNetwork = true;
    }

    if (m_isRange)
    {
        QDateTime payDay = QDateTime::fromSecsSinceEpoch(item.date_to_secs);
        if (payDay >= m_begin && payDay <= m_end)
            isPeriod = true;
    }
    else
    {
        if (m_currentPeriod == ALL_DAY_TEXT ||
            (MAIN_PERIOD_TYPE.contains(m_currentPeriod) && m_daysSet.contains(item.date)))
        {
            isPeriod = true;
        }
    }

    if (m_isLastActions && isNetwork)
    {
        isLast = isLastActionsAccepted(model, source_row);
    }
    else if (!m_isLastActions)
    {
        isLast = true;
    }

    if (m_currentStatus == "All statuses")
    {
        isStatus = true;
    }
    else
    {
        if (m_currentStatus == "Declined")
        {
            if ("DECLINED" == item.tx_status)
            {
                isStatus = true;
            }
        }
        else if (item.status == m_currentStatus && "DECLINED" != item.tx_status)
        {
            isStatus = true;
        }
    }

    if (m_filterString.isEmpty() || checkText(item, m_filterString))
    {
        isFilter = true;
    }

    const bool accept = isNetwork && isPeriod && isLast && isStatus && isFilter;
    if (accept)
    {
        // Count only accepted items within this filtering pass for limiting
        ++m_acceptedInPass;
    }

    // Ensure count refresh after a full pass over source rows
    if (model && source_row == model->size() - 1)
    {
        // Immediately publish the counted number of accepted rows for this pass
        auto self = const_cast<DapHistoryProxyModel *>(this);
        const quint64 currentPass = self->m_passId;
        self->m_count = m_acceptedInPass;
        self->tryCountChanged();

        // Then asynchronously sync with actual rowCount once proxy finishes applying mapping
        QTimer::singleShot(0, self, [self, currentPass]()
                           {
            if (currentPass != self->m_passId)
                return;
            self->m_count = self->rowCount();
            self->tryCountChanged(); });
    }

    return accept;
}

void DapHistoryProxyModel::setNetworkFilter(const QString &value)
{
    if (m_networkFilter != value)
    {
        m_networkFilter = value;
        m_passInitialized = false; // force new pass init
        invalidateFilter();
        scheduleCountUpdate();
        emit sigUpdatedFiltrNetwork();
    }
}

void DapHistoryProxyModel::setCurrentPeriod(const QVariant &str)
{
    if (m_currentPeriod != str.toStringList()[0] || m_isRange != (str.toStringList()[1] == "true"))
    {
        m_currentPeriod = str.toStringList()[0];
        m_isRange = str.toStringList()[1] == "true";

        if (m_isRange)
        {
            int index = m_currentPeriod.indexOf('-');

            auto getDate = [](const QString &date) -> QDateTime
            {
                return QDateTime::fromString(date, "dd.MM.yyyy");
            };

            m_begin = getDate(m_currentPeriod.mid(0, index));
            m_end = getDate(m_currentPeriod.mid(index + 1));
            m_end = m_end.addMSecs(86399999); // 00:00:00 + 23:59:59:9999
        }
        else
        {
            // Initialize days set for non-range periods
            initializeDaysSet();
        }

        m_passInitialized = false; // force new pass init
        invalidateFilter();
        scheduleCountUpdate();
    }
}

void DapHistoryProxyModel::setLastActions(bool flag)
{
    if (m_isLastActions != flag)
    {
        m_isLastActions = flag;
        m_passInitialized = false; // force new pass init
        invalidateFilter();
        scheduleCountUpdate();
    }
}

void DapHistoryProxyModel::setCurrentStatus(const QString &str)
{
    if (m_currentStatus != str)
    {
        m_currentStatus = str;
        m_passInitialized = false; // force new pass init
        invalidateFilter();
        scheduleCountUpdate();
    }
}

void DapHistoryProxyModel::setFilterString(const QString &str)
{
    if (m_filterString != str)
    {
        m_filterString = str;
        m_passInitialized = false; // force new pass init
        invalidateFilter();
        scheduleCountUpdate();
    }
}

void DapHistoryProxyModel::resetAndInvalidate()
{
    m_passInitialized = false;
    m_acceptedInPass = 0;
    m_tmpDataLastActions.clear();
    
    QSortFilterProxyModel::invalidate();
    
    emit layoutAboutToBeChanged();
    emit layoutChanged();
    
    scheduleCountUpdate();
}

void DapHistoryProxyModel::invalidate()
{
    m_passInitialized = false;
    invalidateFilter();
}

bool DapHistoryProxyModel::checkText(const HistoryItem &item, const QString &str) const
{
    QString fstr = str.toLower();

    if (item.network.isEmpty() || (item.token.isEmpty() && item.tx_status != "PROCESSING") || item.tx_status.isEmpty() ||
        item.status.isEmpty() || item.value.isEmpty() || item.date.isEmpty())
        return false;

    if (item.network.toLower().indexOf(fstr) >= 0)
        return true;

    if (item.token.toLower().indexOf(fstr) >= 0)
        return true;

    QString statusStr = item.tx_status == "ACCEPTED" || item.tx_status == "PROCESSING" ? item.status : "Declined";
    if (statusStr.toLower().indexOf(fstr) >= 0)
        return true;

    if (item.value.toLower().indexOf(fstr) >= 0)
        return true;

    if (item.tx_hash.toLower().indexOf(fstr) >= 0)
        return true;

    return false;
}

void DapHistoryProxyModel::tryCountChanged()
{
    emit countChanged(m_count);
}

void DapHistoryProxyModel::resetCount()
{
    m_count = 0;
    tryCountChanged();
}

QString DapHistoryProxyModel::getNetworkFiltr()
{
    return m_networkFilter;
}

void DapHistoryProxyModel::resetCountOnModelReset()
{
    resetCount();
    m_passInitialized = false;
}

void DapHistoryProxyModel::initializeDaysSet()
{
    m_daysSet.clear();

    if (!m_isRange)
    {
        QDateTime currDate = QDateTime::currentDateTime();

        if (m_currentPeriod == TODAY_TEXT)
        {
            m_daysSet.insert(currDate.toString("yyyy-MM-dd"));
        }
        else if (m_currentPeriod == YESTERDAY_TEXT)
        {
            m_daysSet.insert(currDate.addDays(-1).toString("yyyy-MM-dd"));
        }
        else if (m_currentPeriod == LAST_WEEK_TEXT)
        {
            for (auto i = 0; i < 7; ++i)
                m_daysSet.insert(currDate.addDays(-i).toString("yyyy-MM-dd"));
        }
    }
}

void DapHistoryProxyModel::scheduleCountUpdate()
{
    // Update count asynchronously to reflect the final filtered rowCount
    QTimer::singleShot(0, this, [this]()
                       {
        int newCount = rowCount();
        // Guard: avoid overriding a valid non-zero count with transient zero during resets
        if (newCount == 0 && m_count > 0)
        {
            return;
        }
        m_count = newCount;
        tryCountChanged(); });
}

bool DapHistoryProxyModel::isLastActionsAccepted(const DapGenericModel<HistoryItem>* model, int source_row) const
{
    if (!model || source_row < 0 || source_row >= model->size())
        return false;

    const bool allNetworks = (m_networkFilter == "All");

    auto dateOf = [](qint64 secs) -> QDate {
        return secs > 0 ? QDateTime::fromSecsSinceEpoch(secs, Qt::UTC).date() : QDate();
    };

    const HistoryItem &current = model->getItem(source_row);
    if (current.date_to_secs <= 0 || current.tx_hash.isEmpty())
        return false;
    if (!allNetworks && current.network != m_networkFilter)
        return false;

    QDate day1, day2;
    int accepted = 0;

    for (int row = 0; row <= source_row; ++row)
    {
        const HistoryItem &it = model->getItem(row);

        if (it.date_to_secs <= 0 || it.tx_hash.isEmpty())
            continue;
        if (!allNetworks && it.network != m_networkFilter)
            continue;

        const QDate d = dateOf(it.date_to_secs);
        if (!d.isValid())
            continue;

        if (!day1.isValid())
            day1 = d;
        else if (!day2.isValid() && d != day1)
            day2 = d;

        const bool inTwoDays = (d == day1) || (day2.isValid() && d == day2);

        if (!inTwoDays)
        {
            if (day2.isValid())
                return false;
            continue;
        }

        ++accepted;

        if (accepted > MAX_TRANSACTIONS_LAST_ACTIONS)
            return false;

        if (row == source_row)
            return true;
    }

    return false;
}
