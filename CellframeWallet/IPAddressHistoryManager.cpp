#include "IPAddressHistoryManager.h"
#include <QDebug>
#include <QRegularExpressionValidator>

const QString IPAddressHistoryManager::SETTINGS_KEY_HISTORY = "ip_address_history";

IPAddressHistoryManager::IPAddressHistoryManager(QObject *parent)
    : QObject(parent)
    , m_settings(new QSettings(this))
{
    loadHistory();
}

IPAddressHistoryManager::~IPAddressHistoryManager()
{
    saveHistory();
}

QStringList IPAddressHistoryManager::getHistory() const
{
    return m_history;
}

void IPAddressHistoryManager::addToHistory(const QString &address)
{
    if (address.trimmed().isEmpty()) {
        qWarning() << "IPAddressHistoryManager: Cannot add empty address to history";
        return;
    }

    if (!isValidAddress(address)) {
        qWarning() << "IPAddressHistoryManager: Invalid address format:" << address;
        return;
    }

    QString trimmedAddress = address.trimmed();
    
    // Remove if already exists (to move to top)
    m_history.removeAll(trimmedAddress);
    
    // Add to beginning
    m_history.prepend(trimmedAddress);
    
    // Limit history size
    while (m_history.size() > MAX_HISTORY_SIZE) {
        m_history.removeLast();
    }
    
    saveHistory();
    emit sigHistoryChanged();
    
    qDebug() << "IPAddressHistoryManager: Added address to history:" << trimmedAddress;
}

void IPAddressHistoryManager::clearHistory()
{
    m_history.clear();
    saveHistory();
    emit sigHistoryChanged();
    emit sigHistoryIsEmpty();
    qDebug() << "IPAddressHistoryManager: History cleared";
}

bool IPAddressHistoryManager::isValidAddress(const QString &address) const
{
    if (address.trimmed().isEmpty()) {
        return false;
    }

    QString trimmedAddress = address.trimmed();
    
    // Check if it's IP address with optional port
    if (isValidIPAddress(trimmedAddress)) {
        return true;
    }
    
    // Check if it's domain name with optional port
    if (isValidDomainName(trimmedAddress)) {
        return true;
    }
    
    return false;
}

void IPAddressHistoryManager::removeFromHistory(const QString &address)
{
    if (m_history.removeAll(address.trimmed()) > 0) {
        saveHistory();
        emit sigHistoryChanged();
        qDebug() << "IPAddressHistoryManager: Removed address from history:" << address;
    }

    if(!m_history.length())
        emit sigHistoryIsEmpty();
}

int IPAddressHistoryManager::getHistorySize() const
{
    return m_history.size();
}

void IPAddressHistoryManager::loadHistory()
{
    m_history = m_settings->value(SETTINGS_KEY_HISTORY, QStringList()).toStringList();
    qDebug() << "IPAddressHistoryManager: Loaded" << m_history.size() << "addresses from history";
}

void IPAddressHistoryManager::saveHistory()
{
    m_settings->setValue(SETTINGS_KEY_HISTORY, m_history);
    qDebug() << "IPAddressHistoryManager: Saved" << m_history.size() << "addresses to history";
}

bool IPAddressHistoryManager::isValidIPAddress(const QString &address) const
{
    // Split address and port
    QStringList parts = address.split(':');
    if (parts.size() > 2) {
        return false; // Too many colons
    }
    
    QString ipPart = parts[0];
    QString portPart = parts.size() == 2 ? parts[1] : QString();
    
    // Validate IP address
    QRegularExpression ipRegex(R"(^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$)");
    if (!ipRegex.match(ipPart).hasMatch()) {
        return false;
    }
    
    // Validate port if present
    if (!portPart.isEmpty() && !isValidPort(portPart)) {
        return false;
    }
    
    return true;
}

bool IPAddressHistoryManager::isValidDomainName(const QString &address) const
{
    // Split address and port
    QStringList parts = address.split(':');
    if (parts.size() > 2) {
        return false; // Too many colons
    }
    
    QString domainPart = parts[0];
    QString portPart = parts.size() == 2 ? parts[1] : QString();
    
    // Basic domain name validation
    QRegularExpression domainRegex(R"(^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)*$)");
    if (!domainRegex.match(domainPart).hasMatch()) {
        return false;
    }
    
    // Validate port if present
    if (!portPart.isEmpty() && !isValidPort(portPart)) {
        return false;
    }
    
    return true;
}

bool IPAddressHistoryManager::isValidPort(const QString &port) const
{
    bool ok;
    int portNumber = port.toInt(&ok);
    return ok && portNumber >= 1 && portNumber <= 65535;
} 
