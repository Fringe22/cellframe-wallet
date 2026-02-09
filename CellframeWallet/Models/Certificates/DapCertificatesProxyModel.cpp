#include "DapCertificatesProxyModel.h"
#include "DapCertificateItem.h"
#include "generic/DapGenericModel.h"
#include <QDebug>

// Filter type constants
const QString DapCertificatesProxyModel::FILTER_ALL = "all";
const QString DapCertificatesProxyModel::FILTER_WALLET_ALL = "w_cert";
const QString DapCertificatesProxyModel::FILTER_NODE_ALL = "n_cert";
const QString DapCertificatesProxyModel::FILTER_WALLET_PUBLIC = "pub_w_cert";
const QString DapCertificatesProxyModel::FILTER_WALLET_PRIVATE = "priv_w_cert";
const QString DapCertificatesProxyModel::FILTER_NODE_PUBLIC = "pub_n_cert";
const QString DapCertificatesProxyModel::FILTER_NODE_PRIVATE = "priv_n_cert";
const QString DapCertificatesProxyModel::FILTER_ALL_PUBLIC = "all_public";
const QString DapCertificatesProxyModel::FILTER_ALL_PRIVATE = "all_private";

DapCertificatesProxyModel::DapCertificatesProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    qDebug() << "[DapCertificatesProxyModel] Certificates proxy model initialized with filter type:" << m_filterType;
    
    connect(this, &QSortFilterProxyModel::sourceModelChanged, this, [this]()
    {
        if(sourceModel())
        {
            connect(sourceModel(), SIGNAL(sizeChanged()), this, SIGNAL(sizeChanged()));
            connect(sourceModel(), SIGNAL(sizeChanged()), this, SIGNAL(countChanged()));
        }
    });
    
    // Connect model data change signals to countChanged for automatic updates
    connect(this, &QAbstractItemModel::rowsInserted, this, &DapCertificatesProxyModel::countChanged);
    connect(this, &QAbstractItemModel::rowsRemoved, this, &DapCertificatesProxyModel::countChanged);
    connect(this, &QAbstractItemModel::modelReset, this, &DapCertificatesProxyModel::countChanged);
}

void DapCertificatesProxyModel::setFilterType(const QString& filterType)
{
    if(m_filterType != filterType)
    {
        qDebug() << "[DapCertificatesProxyModel] Changing filter type from" << m_filterType << "to" << filterType;
        m_filterType = filterType;
        invalidateFilter();
        emit filterTypeChanged(m_filterType);
        emit sizeChanged();
        emit countChanged();
    }
}

void DapCertificatesProxyModel::setNameFilter(const QString& nameFilter)
{
    if(m_nameFilter != nameFilter)
    {
        qDebug() << "[DapCertificatesProxyModel] Changing name filter from" << m_nameFilter << "to" << nameFilter;
        m_nameFilter = nameFilter;
        invalidateFilter();
        emit nameFilterChanged(m_nameFilter);
        emit sizeChanged();
        emit countChanged();
    }
}

void DapCertificatesProxyModel::setFilters(const QString& filterType, const QString& nameFilter)
{
    bool typeChanged = (m_filterType != filterType);
    bool nameChanged = (m_nameFilter != nameFilter);
    
    if(typeChanged || nameChanged)
    {
        qDebug() << "[DapCertificatesProxyModel] Setting combined filters - type:" << filterType 
                 << "name:" << nameFilter;
        
        // Update both filters
        if(typeChanged)
        {
            m_filterType = filterType;
        }
        if(nameChanged)
        {
            m_nameFilter = nameFilter;
        }
        
        // Invalidate filter only once
        invalidateFilter();
        
        // Emit signals for changed filters
        if(typeChanged)
        {
            emit filterTypeChanged(m_filterType);
        }
        if(nameChanged)
        {
            emit nameFilterChanged(m_nameFilter);
        }
        
        // Emit size/count changed signals only once
        emit sizeChanged();
        emit countChanged();
    }
}

bool DapCertificatesProxyModel::filterAcceptsRow(int source_row, const QModelIndex &source_parent) const
{
    Q_UNUSED(source_parent)

    const DapGenericModel<DapCertificateItem>* model = 
        static_cast<const DapGenericModel<DapCertificateItem>*>(sourceModel());
        
    if(!model)
    {
        qWarning() << "[DapCertificatesProxyModel] Source model is not DapGenericModel<DapCertificateItem>";
        return true;
    }

    // Get certificate item - need it for both type and name filtering
    if(source_row >= model->size())
    {
        return false;
    }
    
    const DapCertificateItem& item = model->getItem(source_row);

    // Handle "all" filter - show everything but still apply name filter
    if(m_filterType == FILTER_ALL)
    {
        // Apply name filter even for "all" type filter
        if(!m_nameFilter.isEmpty())
        {
            return item.completeBaseName.contains(m_nameFilter, Qt::CaseInsensitive);
        }
        return true;
    }
    
    // Check if item matches current filter (type + name)
    bool matches = matchesFilter(item.privacy, item.ownership, item.completeBaseName);
    
    return matches;
}

bool DapCertificatesProxyModel::matchesFilter(const QString& privacy, const QString& ownership, const QString& completeBaseName) const
{
    // Apply type filter logic
    bool typeMatches = false;
    
    if(m_filterType == FILTER_ALL)
    {
        typeMatches = true;
    }
    else if(m_filterType == FILTER_WALLET_ALL)
    {
        // All wallet certificates (both private and public)
        typeMatches = ownership == "wallet";
    }
    else if(m_filterType == FILTER_NODE_ALL)
    {
        // All node certificates (both private and public)
        typeMatches = ownership == "node";
    }
    else if(m_filterType == FILTER_WALLET_PUBLIC)
    {
        // Public wallet certificates only
        typeMatches = ownership == "wallet" && privacy == "public";
    }
    else if(m_filterType == FILTER_WALLET_PRIVATE)
    {
        // Private wallet certificates only
        typeMatches = ownership == "wallet" && privacy == "private";
    }
    else if(m_filterType == FILTER_NODE_PUBLIC)
    {
        // Public node certificates only
        typeMatches = ownership == "node" && privacy == "public";
    }
    else if(m_filterType == FILTER_NODE_PRIVATE)
    {
        // Private node certificates only
        typeMatches = ownership == "node" && privacy == "private";
    }
    else if(m_filterType == FILTER_ALL_PUBLIC)
    {
        // All public certificates (both wallet and node)
        typeMatches = privacy == "public";
    }
    else if(m_filterType == FILTER_ALL_PRIVATE)
    {
        // All private certificates (both wallet and node)
        typeMatches = privacy == "private";
    }
    else
    {
        qWarning() << "[DapCertificatesProxyModel] Unknown filter type:" << m_filterType;
        typeMatches = true; // Show all if unknown filter
    }
    
    // Apply name filter if specified
    bool nameMatches = true;
    if(!m_nameFilter.isEmpty())
    {
        nameMatches = completeBaseName.contains(m_nameFilter, Qt::CaseInsensitive);
    }

    bool finalResult = typeMatches && nameMatches;
    return finalResult;
}

QVariantMap DapCertificatesProxyModel::get(int index) const
{   
    // Check if index is valid in proxy model
    if(index < 0 || index >= rowCount())
    {
        qWarning() << "[DapCertificatesProxyModel::get] Invalid filtered index:" << index 
                   << "valid range: 0 to" << (rowCount() - 1);
        return QVariantMap();
    }
    
    // Map proxy index to source model index  
    QModelIndex proxyIndex = this->index(index, 0);
    QModelIndex sourceIndex = mapToSource(proxyIndex);
    
    if(!sourceIndex.isValid())
    {
        qWarning() << "[DapCertificatesProxyModel::get] Failed to map filtered index" << index 
                   << "to source index";
        return QVariantMap();
    }
    
    int realSourceIndex = sourceIndex.row();

    const DapGenericModel<DapCertificateItem>* sourceModel = 
        static_cast<const DapGenericModel<DapCertificateItem>*>(this->sourceModel());
        
    if(!sourceModel)
    {
        qWarning() << "[DapCertificatesProxyModel::get] Source model is null";
        return QVariantMap();
    }
    
    // Delegate to source model's getObject method
    QVariantMap result = sourceModel->getObject(realSourceIndex);
    
    return result;
}

QVariantMap DapCertificatesProxyModel::getObject(int index) const
{
    // Check if index is valid in proxy model
    if(index < 0 || index >= rowCount())
    {
        qWarning() << "[DapCertificatesProxyModel] Invalid index:" << index << "rowCount:" << rowCount();
        return QVariantMap();
    }
    
    // Map proxy index to source model index
    QModelIndex proxyIndex = this->index(index, 0);
    QModelIndex sourceIndex = mapToSource(proxyIndex);
    
    if(!sourceIndex.isValid())
    {
        qWarning() << "[DapCertificatesProxyModel] Failed to map proxy index to source index:" << index;
        return QVariantMap();
    }
    
    // Get source model and delegate getObject call
    const DapGenericModel<DapCertificateItem>* sourceModel = 
        static_cast<const DapGenericModel<DapCertificateItem>*>(this->sourceModel());
        
    if(!sourceModel)
    {
        qWarning() << "[DapCertificatesProxyModel] Source model is null";
        return QVariantMap();
    }

    return sourceModel->getObject(sourceIndex.row());
}

QVariantMap DapCertificatesProxyModel::getObjectByFilePath(const QString& filePath) const
{
    const DapGenericModel<DapCertificateItem>* sourceModel = 
        static_cast<const DapGenericModel<DapCertificateItem>*>(this->sourceModel());
        
    if(!sourceModel)
    {
        qWarning() << "[DapCertificatesProxyModel] Source model is null";
        return QVariantMap();
    }
    
    if(filePath.isEmpty())
    {
        qWarning() << "[DapCertificatesProxyModel] Empty filePath provided";
        return QVariantMap();
    }

    int sourceIndex = -1;
    for(int i = 0; i < sourceModel->size(); ++i)
    {
        const DapCertificateItem& item = sourceModel->getItem(i);
        if(item.filePath == filePath)
        {
            sourceIndex = i;
            break;
        }
    }
    
    if(sourceIndex == -1)
    {
        qDebug() << "[DapCertificatesProxyModel] Certificate not found with filePath:" << filePath;
        return QVariantMap();
    }
    
    const DapCertificateItem& foundItem = sourceModel->getItem(sourceIndex);
    bool passesFilter = matchesFilter(foundItem.privacy, foundItem.ownership, foundItem.completeBaseName);
    
    if(!passesFilter)
    {
        qDebug() << "[DapCertificatesProxyModel] Certificate with filePath" << filePath 
                 << "exists but doesn't pass current filter:" << m_filterType;
        return QVariantMap();
    }
    
    
    return sourceModel->getObject(sourceIndex);
} 
