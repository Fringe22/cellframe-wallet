/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "WcRelayWorker.h"
#include "WcMessageHandler.h"
#include <QDebug>

#define LOG_TAG "[WcRelayWorker]"

namespace WalletConnect {

WcRelayWorker::WcRelayWorker(const QString& projectId, QObject* parent)
    : QObject(parent)
    , m_projectId(projectId)
{
    // Create worker thread - don't parent it to 'this' since we might move things around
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
    
    // Move both to worker thread
    m_relay->moveToThread(m_thread);
    m_messageHandler->moveToThread(m_thread);
    
    // Configure message handler
    m_messageHandler->setRelay(m_relay);
    
    // Forward relay signals
    connect(m_relay, &WcRelay::connected, this, &WcRelayWorker::connected);
    connect(m_relay, &WcRelay::disconnected, this, &WcRelayWorker::disconnected);
    connect(m_relay, &WcRelay::error, this, &WcRelayWorker::error);
    connect(m_relay, &WcRelay::subscribed, this, &WcRelayWorker::subscribed);
    
    // Connect relay messages to handler (both on worker thread - direct connection)
    connect(m_relay, &WcRelay::messageReceived, 
            m_messageHandler, &WcMessageHandler::processMessage, Qt::DirectConnection);
    
    // Also forward raw messages for monitoring
    connect(m_relay, &WcRelay::messageReceived, this, &WcRelayWorker::messageReceived);
    
    // Forward message handler signals to main thread
    connect(m_messageHandler, &WcMessageHandler::sessionProposalReceived, 
            this, &WcRelayWorker::sessionProposalReceived);
    connect(m_messageHandler, &WcMessageHandler::sessionRequestReceived,
            this, &WcRelayWorker::sessionRequestReceived);
    connect(m_messageHandler, &WcMessageHandler::responseSent,
            this, &WcRelayWorker::responseSent);
    connect(m_messageHandler, &WcMessageHandler::processingError,
            this, &WcRelayWorker::processingError);
    
    // Connect internal signals for thread-safe method invocation (queued to run on relay's thread)
    connect(this, &WcRelayWorker::doConnect, m_relay, [this](const QString& url) {
        m_relay->connectToRelay(url);
    }, Qt::QueuedConnection);
    
    connect(this, &WcRelayWorker::doDisconnect, m_relay, [this]() {
        m_relay->disconnectFromRelay();
    }, Qt::QueuedConnection);
    
    connect(this, &WcRelayWorker::doSubscribe, m_relay, [this](const QString& topic) {
        m_relay->subscribe(topic);
    }, Qt::QueuedConnection);
    
    connect(this, &WcRelayWorker::doUnsubscribe, m_relay, [this](const QString& topic) {
        m_relay->unsubscribe(topic);
    }, Qt::QueuedConnection);
    
    connect(this, &WcRelayWorker::doPublish, m_relay, 
        [this](const QString& topic, const QString& msg, int tag, int ttl, bool prompt) {
            m_relay->publish(topic, msg, tag, ttl, prompt);
        }, Qt::QueuedConnection);
    
    // Cleanup when thread finishes
    connect(m_thread, &QThread::finished, m_relay, &QObject::deleteLater);
    connect(m_thread, &QThread::finished, m_messageHandler, &QObject::deleteLater);
    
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
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, symKey]() {
            m_messageHandler->setSessionKey(symKey);
        }, Qt::QueuedConnection);
    }
}

void WcRelayWorker::setSessionTopic(const QString& topic) {
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, topic]() {
            m_messageHandler->setSessionTopic(topic);
        }, Qt::QueuedConnection);
    }
}

void WcRelayWorker::setPairingKey(const QString& topic, const QByteArray& symKey) {
    if (m_messageHandler) {
        QMetaObject::invokeMethod(m_messageHandler, [this, topic, symKey]() {
            m_messageHandler->setPairingKey(topic, symKey);
        }, Qt::QueuedConnection);
    }
}

void WcRelayWorker::setMethodCallback(WcMessageHandler::MethodCallback callback) {
    if (m_messageHandler) {
        m_messageHandler->setMethodCallback(callback);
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

} // namespace WalletConnect

