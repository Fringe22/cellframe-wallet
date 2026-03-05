#include "DapNotificationController.h"
#include "DapNotificationHistoryModel.h"
#include "DapSystemNotifier.h"

#include <QApplication>
#include <QThread>
#include <QMetaObject>
#include <QUuid>
#include <QDateTime>
#include <QFile>
#include <QDir>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QDebug>

// ─── Singleton ──────────────────────────────────────────────────────

DapNotificationController *DapNotificationController::s_instance = nullptr;

DapNotificationController *DapNotificationController::instance()
{
    if (!s_instance) {
        s_instance = new DapNotificationController();
        // #region agent log
        { QFile f("/home/demlabs/Документы/Projects/cellframe-wallet/.cursor/debug.log"); if(f.open(QIODevice::Append)){f.write(("{\"hypothesisId\":\"H1\",\"location\":\"DapNotificationController.cpp:instance\",\"message\":\"Singleton created\",\"timestamp\":" + QString::number(QDateTime::currentMSecsSinceEpoch()) + "}\n").toUtf8()); f.close();} }
        // #endregion
    }
    return s_instance;
}

// ─── Constructor / Destructor ───────────────────────────────────────

DapNotificationController::DapNotificationController(QObject *parent)
    : QObject(parent)
    , m_historyModel(new DapNotificationHistoryModel(this))
{
    // Display timer — fires when current toast's duration expires
    m_displayTimer = new QTimer(this);
    m_displayTimer->setSingleShot(true);
    connect(m_displayTimer, &QTimer::timeout, this, &DapNotificationController::hideToast);
}

DapNotificationController::~DapNotificationController()
{
    // Force-save history on destruction
    if (m_initialized)
        saveHistory();

    s_instance = nullptr;
}

// ─── Initialization ─────────────────────────────────────────────────

void DapNotificationController::initialize(const QString &dataPath, const QString &appIcon)
{
    if (m_initialized)
        return;

    m_initialized = true;
    m_dataPath = dataPath;

    // Ensure data directory exists
    QDir dir(m_dataPath);
    if (!dir.exists())
        dir.mkpath(".");

    // Create platform-specific system notifier
    m_systemNotifier = DapSystemNotifier::create(this);
    m_systemNotifier->initialize(appIcon);

    connect(m_systemNotifier, &DapSystemNotifier::notificationClicked,
            this, &DapNotificationController::notificationClicked);

    // Load persisted history
    loadHistory();

    qInfo() << "[DapNotificationController] Initialized, data path:" << m_dataPath
            << ", history entries:" << m_historyModel->count();

    // #region agent log
    { QFile f("/home/demlabs/Документы/Projects/cellframe-wallet/.cursor/debug.log"); if(f.open(QIODevice::Append)){f.write(("{\"hypothesisId\":\"H2\",\"location\":\"DapNotificationController.cpp:initialize\",\"message\":\"Initialized OK\",\"data\":{\"dataPath\":\"" + m_dataPath + "\",\"historyCount\":" + QString::number(m_historyModel->count()) + "},\"timestamp\":" + QString::number(QDateTime::currentMSecsSinceEpoch()) + "}\n").toUtf8()); f.close();} }
    // #endregion
}

// ─── Main API ───────────────────────────────────────────────────────

QString DapNotificationController::notify(
    const QString &message,
    int type,
    int target,
    int displayDurationMs)
{
    return notifyWithTitle(QString(), message, type, target, displayDurationMs);
}

QString DapNotificationController::notifyWithTitle(
    const QString &title,
    const QString &message,
    int type,
    int target,
    int displayDurationMs)
{
    if (!m_notificationsEnabled)
        return QString();

    DapNotificationEntry entry;
    entry.id                = QUuid::createUuid().toString(QUuid::WithoutBraces);
    entry.title             = title;
    entry.message           = message;
    entry.type              = type;
    entry.timestamp         = QDateTime::currentMSecsSinceEpoch();
    entry.displayDurationMs = (displayDurationMs > 0) ? displayDurationMs : defaultDuration(type);

    // Thread-safe: route to GUI thread
    ensureGuiThread([this, entry, target]() {
        enqueue(entry, target);
    });

    return entry.id;
}

// ─── Convenience shortcuts ──────────────────────────────────────────

void DapNotificationController::info(const QString &message, int target)
{
    notify(message, static_cast<int>(Type::Info), target);
}

void DapNotificationController::error(const QString &message, int target)
{
    notify(message, static_cast<int>(Type::Error), target);
}

void DapNotificationController::warning(const QString &message, int target)
{
    notify(message, static_cast<int>(Type::Warning), target);
}

// ─── System-only notification ───────────────────────────────────────

void DapNotificationController::systemNotify(const QString &title, const QString &message, int type)
{
    notifyWithTitle(title, message, type, static_cast<int>(System));
}

// ─── Queue control ──────────────────────────────────────────────────

void DapNotificationController::dismissCurrent()
{
    ensureGuiThread([this]() {
        hideToast();
    });
}

void DapNotificationController::clearQueue()
{
    QMutexLocker locker(&m_mutex);
    m_queue.clear();
}

void DapNotificationController::clearAll()
{
    clearQueue();
    dismissCurrent();
    clearHistory();

    if (m_systemNotifier)
        m_systemNotifier->clearAll();
}

// ─── History ────────────────────────────────────────────────────────

void DapNotificationController::clearHistory()
{
    if (m_historyModel)
        m_historyModel->clear();

    scheduleSave();
    emit historyChanged();
}

int DapNotificationController::historyCount() const
{
    return m_historyModel ? m_historyModel->count() : 0;
}

QAbstractListModel *DapNotificationController::historyModel() const
{
    return m_historyModel;
}

// ─── Settings ───────────────────────────────────────────────────────

bool DapNotificationController::notificationsEnabled() const
{
    return m_notificationsEnabled;
}

void DapNotificationController::setNotificationsEnabled(bool enabled)
{
    if (m_notificationsEnabled == enabled)
        return;
    m_notificationsEnabled = enabled;
    emit notificationsEnabledChanged();
}

bool DapNotificationController::systemNotificationsEnabled() const
{
    return m_systemNotificationsEnabled;
}

void DapNotificationController::setSystemNotificationsEnabled(bool enabled)
{
    if (m_systemNotificationsEnabled == enabled)
        return;
    m_systemNotificationsEnabled = enabled;
    emit systemNotificationsEnabledChanged();
}

// ─── Platform ───────────────────────────────────────────────────────

void DapNotificationController::bringToForeground()
{
    if (m_systemNotifier)
        m_systemNotifier->bringToForeground();
}

void DapNotificationController::alertWindow()
{
    if (m_systemNotifier)
        m_systemNotifier->alertWindow();
}

void DapNotificationController::requestPermissions()
{
    if (m_systemNotifier)
        m_systemNotifier->requestPermissions();
}

bool DapNotificationController::hasPermissions() const
{
    return m_systemNotifier ? m_systemNotifier->hasPermissions() : false;
}

// ─── Toast state ────────────────────────────────────────────────────

bool DapNotificationController::toastVisible() const
{
    return m_toastVisible;
}

QString DapNotificationController::toastMessage() const
{
    return m_currentToast.message;
}

QString DapNotificationController::toastTitle() const
{
    return m_currentToast.title;
}

int DapNotificationController::toastType() const
{
    return m_currentToast.type;
}

// ═══════════════════════════════════════════════════════════════════
//  PRIVATE
// ═══════════════════════════════════════════════════════════════════

void DapNotificationController::enqueue(const DapNotificationEntry &entry, int target)
{
    emit notificationReceived(entry.id, entry.message, entry.type);

    // Deliver to requested channels
    if (target & History)
        addToHistory(entry);

    if (target & System)
        deliverToSystem(entry);

    if (target & InApp)
    {
        QMutexLocker locker(&m_mutex);
        m_queue.enqueue(entry);
        // If no toast is currently showing, process immediately
        if (!m_toastVisible)
        {
            locker.unlock();
            processQueue();
        }
    }
}

void DapNotificationController::processQueue()
{
    QMutexLocker locker(&m_mutex);

    if (m_queue.isEmpty() || m_toastVisible)
        return;

    m_currentToast = m_queue.dequeue();
    locker.unlock();

    showToast(m_currentToast);
}

void DapNotificationController::showToast(const DapNotificationEntry &entry)
{
    m_toastVisible = true;
    emit toastVisibleChanged();
    emit toastMessageChanged();
    emit toastTitleChanged();
    emit toastTypeChanged();

    m_displayTimer->setInterval(entry.displayDurationMs);
    m_displayTimer->start();
}

void DapNotificationController::hideToast()
{
    m_displayTimer->stop();
    m_toastVisible = false;
    emit toastVisibleChanged();

    // Delay before next toast to avoid flickering
    QTimer::singleShot(300, this, &DapNotificationController::processQueue);
}

void DapNotificationController::addToHistory(const DapNotificationEntry &entry)
{
    if (!m_historyModel)
        return;

    m_historyModel->addEntry(entry);
    scheduleSave();
    emit historyChanged();
}

void DapNotificationController::deliverToSystem(const DapNotificationEntry &entry)
{
    if (!m_systemNotifier || !m_systemNotificationsEnabled)
        return;

    m_systemNotifier->showNotification(entry.title, entry.message, entry.type);
}

// ─── Persistence ────────────────────────────────────────────────────

QString DapNotificationController::notificationsFilePath() const
{
    return m_dataPath + QDir::separator() + QStringLiteral("notifications.json");
}

void DapNotificationController::loadHistory()
{
    const QString filePath = notificationsFilePath();
    QFile file(filePath);

    if (!file.exists())
        return;

    if (!file.open(QIODevice::ReadOnly))
    {
        qWarning() << "[DapNotificationController] Failed to open" << filePath;
        return;
    }

    QByteArray data = file.readAll();
    file.close();

    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(data, &parseError);
    if (parseError.error != QJsonParseError::NoError)
    {
        qWarning() << "[DapNotificationController] JSON parse error:" << parseError.errorString();
        return;
    }

    QJsonObject root = doc.object();
    QJsonArray arr = root.value("notifications").toArray();

    QVector<DapNotificationEntry> entries;
    entries.reserve(arr.size());

    for (const QJsonValue &val : arr)
    {
        entries.append(DapNotificationEntry::fromJson(val.toObject()));
    }

    m_historyModel->setEntries(entries);
    qDebug() << "[DapNotificationController] Loaded" << entries.size() << "history entries";
}

void DapNotificationController::saveHistory()
{
    if (!m_historyModel || m_dataPath.isEmpty())
        return;

    const auto &entries = m_historyModel->entries();

    QJsonArray arr;
    for (const auto &entry : entries)
        arr.append(entry.toJson());

    QJsonObject root;
    root["version"]       = 1;
    root["notifications"] = arr;

    QJsonDocument doc(root);
    QByteArray jsonData = doc.toJson(QJsonDocument::Compact);

    // Enforce max file size — trim oldest entries if needed
    while (jsonData.size() > MAX_FILE_SIZE_BYTES && arr.size() > 1)
    {
        arr.removeLast();
        root["notifications"] = arr;
        doc = QJsonDocument(root);
        jsonData = doc.toJson(QJsonDocument::Compact);
    }

    const QString filePath = notificationsFilePath();
    QFile file(filePath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate))
    {
        qWarning() << "[DapNotificationController] Failed to write" << filePath;
        return;
    }

    file.write(jsonData);
    file.close();

    qDebug() << "[DapNotificationController] Saved" << arr.size() << "entries,"
             << jsonData.size() << "bytes";
}

void DapNotificationController::scheduleSave()
{
    if (!m_saveTimer)
    {
        m_saveTimer = new QTimer(this);
        m_saveTimer->setSingleShot(true);
        m_saveTimer->setInterval(2000); // 2-second debounce
        connect(m_saveTimer, &QTimer::timeout, this, &DapNotificationController::saveHistory);
    }
    m_saveTimer->start();
}

int DapNotificationController::defaultDuration(int type) const
{
    switch (type)
    {
    case static_cast<int>(Type::Info):    return 3000;
    case static_cast<int>(Type::Warning): return 4000;
    case static_cast<int>(Type::Error):   return 5000;
    default:                              return 3000;
    }
}

void DapNotificationController::ensureGuiThread(std::function<void()> fn)
{
    if (QThread::currentThread() == qApp->thread())
    {
        fn();
    }
    else
    {
        QMetaObject::invokeMethod(this, std::move(fn), Qt::QueuedConnection);
    }
}
