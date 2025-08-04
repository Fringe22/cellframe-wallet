#include "DapModuleDiagnostics.h"

DapModuleDiagnostics::DapModuleDiagnostics(DapModulesController *parent)
    : DapAbstractModule(parent)
{
    s_flagSendData        = ConfigDataManger().getSettings()->value("SendData").toBool();
    s_node_list_selected  = ConfigDataManger().getSettings()->value("s_node_list_selected").toJsonDocument();

    // Create objects ONCE - thread and timer
    s_thread = new QThread();
    s_node_list_timer = new QTimer();
    s_node_list_timer->setSingleShot(false);
    
    // Create diagnostic object with proper parent for thread safety
    m_diagnostic = new AbstractDiagnostic();
    
    // Use QueuedConnection for thread safety
    connect(s_node_list_timer, &QTimer::timeout,
            this, &DapModuleDiagnostics::slot_update_node_list,
            Qt::QueuedConnection);
}

void DapModuleDiagnostics::setStatusProcessing(bool status)
{
    if(status)
    {
        // ACTIVATE - resume diagnostics and start thread/timer
        m_diagnostic->resumeDiagnostics();
        
        // Only move timer to thread if it's currently in main thread
        if (s_node_list_timer->thread() == QCoreApplication::instance()->thread()) {
            s_node_list_timer->moveToThread(s_thread);
            qDebug() << "Timer moved to worker thread";
        } else {
            qDebug() << "Timer already in worker thread, skipping moveToThread";
        }
        
        // Start thread first
        s_thread->start();
        
        // Wait a bit for thread to initialize
        QThread::msleep(10);

        // Start timer AFTER thread is started and objects are moved
        QMetaObject::invokeMethod(s_node_list_timer, "start", Qt::QueuedConnection, 
                                 Q_ARG(int, 10000));

        connect(m_diagnostic, &AbstractDiagnostic::diagtool_socket_change_status,
                this, &DapModuleDiagnostics::slot_connect_status_changed,
                Qt::QueuedConnection);

        connect(m_diagnostic, &AbstractDiagnostic::data_updated,
                this, &DapModuleDiagnostics::slot_diagnostic_data,
                Qt::QueuedConnection);

        m_diagnostic->set_node_list(s_node_list_selected);
        slot_update_node_list();

        m_diagnostic->changeDataSending(s_flagSendData);
        s_socketConnectStatus = m_diagnostic->getConnectDiagStatus();
        emit socketConnectStatusChanged();
    }
    else
    {
        // DEACTIVATE - pause diagnostics and stop timer/thread
        m_diagnostic->pauseDiagnostics();
        
        // Stop timer safely
        QMetaObject::invokeMethod(s_node_list_timer, "stop", Qt::QueuedConnection);

        if (s_thread && s_thread->isRunning()) {
            s_thread->quit();
            s_thread->wait();
        }
        
        if (m_diagnostic) {
            disconnect(m_diagnostic, nullptr, this, nullptr);
        }

        s_socketConnectStatus = false;
        emit socketConnectStatusChanged();

        setDataIsLoad(false);
    }
}

DapModuleDiagnostics::~DapModuleDiagnostics()
{
    if (s_thread) {
        s_thread->quit();
        s_thread->wait();
        s_thread->deleteLater();
        s_thread = nullptr;
    }
    if (m_diagnostic) {
        disconnect(m_diagnostic, nullptr, this, nullptr);
        m_diagnostic->deleteLater();
        m_diagnostic = nullptr;
    }
}

void DapModuleDiagnostics::slot_connect_status_changed(bool status)
{
    s_socketConnectStatus = status;
    if(s_socketConnectStatus)
        m_diagnostic->changeDataSending(s_flagSendData);

    emit socketConnectStatusChanged();
}

void DapModuleDiagnostics::slot_diagnostic_data(QJsonDocument data)
{
    setDataIsLoad(true);
    emit signalDiagnosticData(data.toJson()); // sig update gui local data
}

void DapModuleDiagnostics::slot_update_node_list()
{
    // Use QMetaObject::invokeMethod to call methods on main thread object
    QMetaObject::invokeMethod(this, [this]() {
        QJsonArray listNoMacInfo;
        QJsonDocument data = m_diagnostic->get_list_data(listNoMacInfo);
        QJsonDocument keys = m_diagnostic->get_list_keys(listNoMacInfo);
        try_update_data(keys, data);
        
        // Call update_full_data directly since we're already in main thread
        m_diagnostic->update_full_data();
    }, Qt::QueuedConnection);
}

void DapModuleDiagnostics::try_update_data(const QJsonDocument list, const QJsonDocument data)
{
    QJsonDocument buffListNode = list;
    if(buffListNode.toJson() != s_node_list.toJson())
    {
        s_node_list = buffListNode;
        emit nodeListChanged();
    }

    buffListNode.setArray(m_diagnostic->s_selected_nodes_list);
    if(buffListNode.toJson() != s_node_list_selected.toJson())
    {
        s_node_list_selected = std::move(buffListNode);
        emit nodeListSelectedChanged();
    }

    QJsonDocument buffData = data;
    if(buffData.toJson() != s_data_selected_nodes.toJson())
    {
        s_data_selected_nodes = std::move(buffData);
        DapDiagnosticModel().setModel(&s_data_selected_nodes);
    }

    emit nodesCountChanged();
}

void DapModuleDiagnostics::addNodeToList(QString mac)
{
    QJsonArray arr = s_node_list_selected.array();
    for(const QJsonValue& objectJson: std::as_const(arr))
    {
        if(objectJson.toObject()["mac"].toString() == mac)
        {
            return;
        }
    }
    QJsonObject obj;
    obj.insert("mac", mac);
    arr.insert(0, obj);
    updateNode(arr);
}

void DapModuleDiagnostics::removeNodeFromList(QString mac)
{
    QJsonArray arr = s_node_list_selected.array();
    QJsonArray newArr;
    for(const auto &item : std::as_const(arr))
    {
        QJsonObject obj = item.toObject();
        if(obj["mac"].toString() == mac)
        {
            continue;
        }
        newArr.append(obj);
    }

    updateNode(newArr);
}

void DapModuleDiagnostics::updateNode(const QJsonArray& array)
{
    s_node_list_selected.setArray(array);

    ConfigDataManger().getSettings()->setValue("s_node_list_selected", s_node_list_selected);
    m_diagnostic->set_node_list(s_node_list_selected);

    emit nodeListSelectedChanged();
    slot_update_node_list();
}

void DapModuleDiagnostics::searchSelectedNodes(QString filtr)
{
    QJsonArray arr = s_node_list_selected.array();
    QJsonArray newArr;

    for (const auto &item : std::as_const(arr))
    {
        QJsonObject obj = item.toObject();

        if (obj["mac"].toString().toLower().contains(filtr.toLower()))
        {
            newArr.append(obj);
        }
    }

    QJsonDocument result;
    result.setArray(newArr);
    emit filtrSelectedNodesDone(result.toJson());
}

void DapModuleDiagnostics::searchAllNodes(QString filtr)
{
    QJsonArray arr = s_node_list.array();
    QJsonArray newArr;

    for (const auto &item : std::as_const(arr))
    {
        QJsonObject obj = item.toObject();

        if (obj["mac"].toString().toLower().contains(filtr.toLower()))
        {
            newArr.append(obj);
        }
    }

    QJsonDocument result;
    result.setArray(newArr);
    emit filtrAllNodesDone(result.toJson());
}

QByteArray DapModuleDiagnostics::nodeListSelected() const
{
    return s_node_list_selected.toJson();
}

QByteArray DapModuleDiagnostics::nodeList() const
{
    return s_node_list.toJson();
}

QByteArray DapModuleDiagnostics::dataSelectedNodes() const
{
    return s_data_selected_nodes.toJson();
}

QByteArray DapModuleDiagnostics::getDiagData() const
{
    return m_diagnostic->get_full_info().toJson();
}

int DapModuleDiagnostics::trackedNodesCount() const
{
    return s_node_list_selected.array().count();
}

int DapModuleDiagnostics::allNodesCount() const
{
    return s_node_list.array().count();
}

bool DapModuleDiagnostics::flagSendData() const
{
    return s_flagSendData;
}

bool DapModuleDiagnostics::socketConnectStatus() const
{
    return s_socketConnectStatus;
}

void DapModuleDiagnostics::setflagSendData (const bool &flagSendData)
{
    if(s_flagSendData == flagSendData)
        return;

    s_flagSendData = flagSendData;

    ConfigDataManger().getSettings()->setValue("SendData", s_flagSendData);
    m_diagnostic->changeDataSending(s_flagSendData);
    emit flagSendDataChanged();
}

