/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 *
 * Common (platform-independent) implementation of DapPlatformNotifier.
 * Platform-specific methods (platform*) live in per-platform .cpp files.
 */

#include "DapPlatformNotifier.h"

#include <QGuiApplication>
#include <QDebug>
#include <QSettings>

static const char* LOG_TAG = "[PlatformNotifier]";

namespace Dap {

// ─── Singleton ──────────────────────────────────────────────────────

DapPlatformNotifier* DapPlatformNotifier::s_instance = nullptr;

DapPlatformNotifier* DapPlatformNotifier::instance() {
    if (!s_instance)
        s_instance = new DapPlatformNotifier(qApp);
    return s_instance;
}

DapPlatformNotifier::DapPlatformNotifier(QObject* parent)
    : QObject(parent)
{
    QSettings settings;
    m_notificationsEnabled = settings.value("notifications/enabled", true).toBool();
    m_soundEnabled         = settings.value("notifications/sound",   true).toBool();

    qInfo() << LOG_TAG << "Created, notifications:" << m_notificationsEnabled
            << "sound:" << m_soundEnabled;
}

DapPlatformNotifier::~DapPlatformNotifier() {
    platformCleanup();
    s_instance = nullptr;
}

// ─── Initialization ─────────────────────────────────────────────────

void DapPlatformNotifier::initialize(const QString& appIcon) {
    if (m_initialized) {
        qDebug() << LOG_TAG << "Already initialized";
        return;
    }

    qInfo() << LOG_TAG << "Initializing...";
    platformInit(appIcon);
    m_initialized = true;
    qInfo() << LOG_TAG << "Initialized successfully";
}

// ─── Settings ───────────────────────────────────────────────────────

void DapPlatformNotifier::setNotificationsEnabled(bool enabled) {
    if (m_notificationsEnabled != enabled) {
        m_notificationsEnabled = enabled;
        QSettings settings;
        settings.setValue("notifications/enabled", enabled);
        emit notificationsEnabledChanged();
        qInfo() << LOG_TAG << "Notifications" << (enabled ? "enabled" : "disabled");
    }
}

void DapPlatformNotifier::setSoundEnabled(bool enabled) {
    if (m_soundEnabled != enabled) {
        m_soundEnabled = enabled;
        QSettings settings;
        settings.setValue("notifications/sound", enabled);
        emit soundEnabledChanged();
    }
}

// ─── Public API (delegates to platform*) ────────────────────────────

void DapPlatformNotifier::showApprovalRequired(
    const QString& dAppName,
    const QString& method,
    const QString& requestId,
    const QVariantMap& params)
{
    if (!m_notificationsEnabled) {
        qDebug() << LOG_TAG << "Notifications disabled, skipping approval notification";
        return;
    }

    m_pendingRequestId = requestId;

    QString title   = tr("Approval Required");
    QString message = tr("%1 requests approval for '%2'").arg(dAppName, method);

    if (params.contains("network"))
        message += QString("\nNetwork: %1").arg(params["network"].toString());
    if (params.contains("amount"))
        message += QString("\nAmount: %1").arg(params["amount"].toString());

    qInfo() << LOG_TAG << "Showing approval notification for" << dAppName << method;
    platformShowApproval(title, message);
}

void DapPlatformNotifier::showSessionProposal(
    const QString& dAppName,
    const QString& dAppUrl,
    const QString& proposalId)
{
    if (!m_notificationsEnabled)
        return;

    m_pendingProposalId = proposalId;

    QString title   = tr("Connection Request");
    QString message = tr("%1 wants to connect\n%2").arg(dAppName, dAppUrl);

    qInfo() << LOG_TAG << "Showing session proposal notification for" << dAppName;
    platformShowProposal(title, message);
}

void DapPlatformNotifier::showNotification(
    const QString& title,
    const QString& message,
    const QString& type)
{
    if (!m_notificationsEnabled)
        return;

    qDebug() << LOG_TAG << "Showing notification:" << title << "-" << message;
    platformShowNotification(title, message, type);
}

void DapPlatformNotifier::bringToForeground() {
    qDebug() << LOG_TAG << "Bringing app to foreground";
    platformBringToForeground();
}

void DapPlatformNotifier::alertWindow() {
    qDebug() << LOG_TAG << "Alerting window";
    platformAlertWindow();
}

void DapPlatformNotifier::clearAllNotifications() {
    qDebug() << LOG_TAG << "Clearing all notifications";
    platformClearAll();
    m_pendingRequestId.clear();
    m_pendingProposalId.clear();
}

void DapPlatformNotifier::requestPermissions() {
    platformRequestPermissions();
}

bool DapPlatformNotifier::hasPermissions() const {
    return platformHasPermissions();
}

} // namespace Dap
