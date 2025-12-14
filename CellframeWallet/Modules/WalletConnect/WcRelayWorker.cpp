/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcRelayWorker.h"
#include "WcMessageHandler.h"
#include <QDebug>
#include <QMetaObject>

#define LOG_TAG "[WcRelayWorker]"

namespace WalletConnect {

WcRelayWorker::WcRelayWorker(const QString& projectId, QObject* parent)
    : QObject(parent)
    , m_projectId(projectId)
{
    // Create worker thread
    m_thread = new QThread();
    m_thread->setObjectName("WcRelayThread");
    
    qInfo() << LOG_TAG << "Created with project ID:" << m_projectId;
}

WcRelayWorker::~WcRelayWorker() {
    stop();
    delete m_thread;
    m_thread = nullptr;
    qInfo() << LOG_TAG << "Destroyed";
}

void WcRelayWorker::start() {
    QMutexLocker locker(&m_mutex);
    if (m_started) {
        qWarning() << LOG_TAG << "Already started";
        return;
    }
    
    qInfo() << LOG_TAG << "Starting worker thread...";
    
    // Create relay and message handler - they will be moved to thread
    m_relay = new WcRelay(m_projectId);  // no parent - will be moved
    m_messageHandler = new WcMessageHandler();  // no parent - will be moved
    
    // Apply any pending keys that were set before start() was called
    applyPendingKeys();
    
    // Move both to worker thread
    m_relay->moveToThread(m_thread);
    m_messageHandler->moveToThread(m_thread);
    
    // Setup all connections
    setupConnections();
    
    // Cleanup when thread finishes
    QObject::connect(m_thread, &QThread::finished, m_relay, &QObject::deleteLater);
    QObject::connect(m_thread, &QThread::finished, m_messageHandler, &QObject::deleteLater);
    
    // Start the thread
    m_thread->start(QThread::HighPriority);
    m_started = true;
    
    qInfo() << LOG_TAG << "Worker thread started with message handler";
}

void WcRelayWorker::stop() {
    QMutexLocker locker(&m_mutex);
    if (!m_started) {
        return;
    }
    
    qInfo() << LOG_TAG << "Stopping worker thread...";
    
    // Disconnect relay first (use BlockingQueued to ensure it happens before we quit)
    if (m_relay) {
        QMetaObject::invokeMethod(m_relay, "disconnectFromRelay", Qt::BlockingQueuedConnection);
    }
    
    // Stop thread - relay will be deleted via finished signal connection
    m_thread->quit();
    if (!m_thread->wait(5000)) {
        qWarning() << LOG_TAG << "Thread didn't stop gracefully, terminating...";
        m_thread->terminate();
        m_thread->wait();
    }
    
    m_relay = nullptr;  // Already deleted by deleteLater
    m_messageHandler = nullptr;
    m_started = false;
    qInfo() << LOG_TAG << "Worker thread stopped";
}

bool WcRelayWorker::isConnected() const {
    QMutexLocker locker(&m_mutex);
    return m_relay && m_relay->isConnected();
}

Ed25519KeyPair WcRelayWorker::authKeyPair() const {
    QMutexLocker locker(&m_mutex);
    if (m_relay) {
        return m_relay->authKeyPair();
    }
    return Ed25519KeyPair();
}

// Configuration methods (thread-safe)
void WcRelayWorker::setSessionKey(const QByteArray& symKey) {
    QMutexLocker locker(&m_mutex);
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, symKey]() {
            m_messageHandler->setSessionKey(symKey);
        }, Qt::QueuedConnection);
    } else {
        // Store for later application after m_messageHandler is created
        m_pendingSessionKey = symKey;
        qDebug() << LOG_TAG << "Stored pending session key, length:" << symKey.size();
    }
}

void WcRelayWorker::setSessionTopic(const QString& topic) {
    QMutexLocker locker(&m_mutex);
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, topic]() {
            m_messageHandler->setSessionTopic(topic);
        }, Qt::QueuedConnection);
    } else {
        // Store for later application after m_messageHandler is created
        m_pendingSessionTopic = topic;
        qDebug() << LOG_TAG << "Stored pending session topic:" << topic.left(16);
    }
}

void WcRelayWorker::setPairingKey(const QString& topic, const QByteArray& symKey) {
    QMutexLocker locker(&m_mutex);
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, topic, symKey]() {
            m_messageHandler->setPairingKey(topic, symKey);
        }, Qt::QueuedConnection);
    } else {
        // Store for later application after m_messageHandler is created
        m_pendingPairingKeys[topic] = symKey;
        qDebug() << LOG_TAG << "Stored pending pairing key for topic:" << topic.left(16);
    }
}

void WcRelayWorker::applyPendingKeys() {
    // Apply any stored keys to the message handler
    // Called from start() after m_messageHandler is created
    if (!m_messageHandler) {
        return;
    }
    
    if (!m_pendingSessionKey.isEmpty()) {
        qInfo() << LOG_TAG << "Applying pending session key, length:" << m_pendingSessionKey.size();
        m_messageHandler->setSessionKey(m_pendingSessionKey);
        m_pendingSessionKey.clear();
    }
    
    if (!m_pendingSessionTopic.isEmpty()) {
        qInfo() << LOG_TAG << "Applying pending session topic:" << m_pendingSessionTopic.left(16);
        m_messageHandler->setSessionTopic(m_pendingSessionTopic);
        m_pendingSessionTopic.clear();
    }
    
    for (auto it = m_pendingPairingKeys.begin(); it != m_pendingPairingKeys.end(); ++it) {
        qInfo() << LOG_TAG << "Applying pending pairing key for topic:" << it.key().left(16);
        m_messageHandler->setPairingKey(it.key(), it.value());
    }
    m_pendingPairingKeys.clear();
    
    if (m_pendingMethodCallback) {
        qInfo() << LOG_TAG << "Applying pending method callback";
        m_messageHandler->setMethodCallback(m_pendingMethodCallback);
        m_pendingMethodCallback = nullptr;
    }
}

void WcRelayWorker::setMethodCallback(WcMessageHandler::MethodCallback callback) {
    QMutexLocker locker(&m_mutex);
    if (m_messageHandler) {
        // Use QueuedConnection to safely set callback on worker thread
        QMetaObject::invokeMethod(m_messageHandler, [this, callback]() {
            m_messageHandler->setMethodCallback(callback);
        }, Qt::QueuedConnection);
        qInfo() << LOG_TAG << "Method callback set via queued connection";
    } else {
        // Store for later application after m_messageHandler is created
        m_pendingMethodCallback = callback;
        qDebug() << LOG_TAG << "Stored pending method callback";
    }
}

// Public thread-safe slots that emit internal signals
void WcRelayWorker::connectToRelay(const QString& relayUrl) {
    qInfo() << LOG_TAG << "Queuing connect to:" << relayUrl;
    emit doConnect(relayUrl);
}

void WcRelayWorker::disconnectFromRelay() {
    qInfo() << LOG_TAG << "Queuing disconnect";
    emit doDisconnect();
}

void WcRelayWorker::subscribe(const QString& topic) {
    qInfo() << LOG_TAG << "Queuing subscribe to:" << topic.left(16);
    emit doSubscribe(topic);
}

void WcRelayWorker::unsubscribe(const QString& topic) {
    qInfo() << LOG_TAG << "Queuing unsubscribe from:" << topic.left(16);
    emit doUnsubscribe(topic);
}

void WcRelayWorker::publish(const QString& topic, const QString& message, 
                            int tag, int ttl, bool prompt) {
    emit doPublish(topic, message, tag, ttl, prompt);
}

void WcRelayWorker::setupConnections() {
    if (!m_relay || !m_messageHandler) {
        return;
    }
    
    // Configure message handler with relay reference
    m_messageHandler->setRelay(m_relay);
    
    // Forward relay signals to this worker
    QObject::connect(m_relay, &WcRelay::connected, this, &WcRelayWorker::connected);
    QObject::connect(m_relay, &WcRelay::disconnected, this, &WcRelayWorker::disconnected);
    QObject::connect(m_relay, &WcRelay::error, this, &WcRelayWorker::error);
    QObject::connect(m_relay, &WcRelay::subscribed, this, &WcRelayWorker::subscribed);
    
    // Connect relay messages to handler (both on worker thread - direct connection)
    QObject::connect(m_relay, &WcRelay::messageReceived, 
                     m_messageHandler, &WcMessageHandler::processMessage, Qt::DirectConnection);
    
    // Also forward raw messages for monitoring
    QObject::connect(m_relay, &WcRelay::messageReceived, this, &WcRelayWorker::messageReceived);
    
    // Forward message handler signals to main thread
    QObject::connect(m_messageHandler, &WcMessageHandler::sessionProposalReceived, 
                     this, &WcRelayWorker::sessionProposalReceived);
    QObject::connect(m_messageHandler, &WcMessageHandler::sessionRequestReceived,
                     this, &WcRelayWorker::sessionRequestReceived);
    QObject::connect(m_messageHandler, &WcMessageHandler::responseSent,
                     this, &WcRelayWorker::responseSent);
    QObject::connect(m_messageHandler, &WcMessageHandler::processingError,
                     this, &WcRelayWorker::processingError);
    
    // Connect internal signals for thread-safe method invocation
    QObject::connect(this, &WcRelayWorker::doConnect, m_relay, [this](const QString& url) {
        m_relay->connectToRelay(url);
    }, Qt::QueuedConnection);
    
    QObject::connect(this, &WcRelayWorker::doDisconnect, m_relay, [this]() {
        m_relay->disconnectFromRelay();
    }, Qt::QueuedConnection);
    
    QObject::connect(this, &WcRelayWorker::doSubscribe, m_relay, [this](const QString& topic) {
        m_relay->subscribe(topic);
    }, Qt::QueuedConnection);
    
    QObject::connect(this, &WcRelayWorker::doUnsubscribe, m_relay, [this](const QString& topic) {
        m_relay->unsubscribe(topic);
    }, Qt::QueuedConnection);
    
    QObject::connect(this, &WcRelayWorker::doPublish, m_relay, 
        [this](const QString& topic, const QString& msg, int tag, int ttl, bool prompt) {
            m_relay->publish(topic, msg, tag, ttl, prompt);
        }, Qt::QueuedConnection);
}

} // namespace WalletConnect
