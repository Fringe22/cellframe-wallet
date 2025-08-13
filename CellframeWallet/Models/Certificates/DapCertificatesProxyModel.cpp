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

DapCertificatesProxyModel::DapCertificatesProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    qDebug() << "[DapCertificatesProxyModel] Certificates proxy model initialized with filter type:" << m_filterType;
    
    connect(this, &QSortFilterProxyModel::sourceModelChanged, this, [this]()
    {
        if(sourceModel())
        {
            connect(sourceModel(), SIGNAL(sizeChanged()), this, SIGNAL(sizeChanged()));
        }
    });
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

    // Handle "all" filter - show everything
    if(m_filterType == FILTER_ALL)
    {
        return true;
    }

    // Get certificate item
    if(source_row >= model->size())
    {
        return false;
    }
    
    const DapCertificateItem& item = model->getItem(source_row);
    
    // Check if item matches current filter
    bool matches = matchesFilter(item.privacy, item.ownership);
    
    return matches;
}

bool DapCertificatesProxyModel::matchesFilter(const QString& privacy, const QString& ownership) const
{
    // Apply filter logic based on current filter type
    if(m_filterType == FILTER_ALL)
    {
        return true;
    }
    else if(m_filterType == FILTER_WALLET_ALL)
    {
        // All wallet certificates (both private and public)
        return ownership == "wallet";
    }
    else if(m_filterType == FILTER_NODE_ALL)
    {
        // All node certificates (both private and public)
        return ownership == "node";
    }
    else if(m_filterType == FILTER_WALLET_PUBLIC)
    {
        // Public wallet certificates only
        return ownership == "wallet" && privacy == "public";
    }
    else if(m_filterType == FILTER_WALLET_PRIVATE)
    {
        // Private wallet certificates only
        return ownership == "wallet" && privacy == "private";
    }
    else if(m_filterType == FILTER_NODE_PUBLIC)
    {
        // Public node certificates only
        return ownership == "node" && privacy == "public";
    }
    else if(m_filterType == FILTER_NODE_PRIVATE)
    {
        // Private node certificates only
        return ownership == "node" && privacy == "private";
    }
    else
    {
        qWarning() << "[DapCertificatesProxyModel] Unknown filter type:" << m_filterType;
        return true; // Show all if unknown filter
    }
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
    
    // Delegate to source model's getObject method
    return sourceModel->getObject(sourceIndex.row());
}

QVariantMap DapCertificatesProxyModel::getObjectByFilePath(const QString& filePath) const
{
    // Get source model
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
    
    // Search for item with matching filePath in source model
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
    
    // Check if found item passes current filter
    const DapCertificateItem& foundItem = sourceModel->getItem(sourceIndex);
    bool passesFilter = matchesFilter(foundItem.privacy, foundItem.ownership);
    
    if(!passesFilter)
    {
        qDebug() << "[DapCertificatesProxyModel] Certificate with filePath" << filePath 
                 << "exists but doesn't pass current filter:" << m_filterType;
        return QVariantMap();
    }
    
    // Item passes filter, return its data
    qDebug() << "[DapCertificatesProxyModel] Found certificate with filePath:" << filePath 
             << "privacy:" << foundItem.privacy << "ownership:" << foundItem.ownership;
    
    return sourceModel->getObject(sourceIndex);
} 
