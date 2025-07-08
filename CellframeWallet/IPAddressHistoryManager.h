#ifndef IPADDRESSHISTORYMANAGER_H
#define IPADDRESSHISTORYMANAGER_H

#include <QObject>
#include <QStringList>
#include <QSettings>
#include <QRegularExpression>

class IPAddressHistoryManager : public QObject
{
    Q_OBJECT

public:
    explicit IPAddressHistoryManager(QObject *parent = nullptr);
    ~IPAddressHistoryManager();

    // Main API methods
    Q_INVOKABLE QStringList getHistory() const;
    Q_INVOKABLE void addToHistory(const QString &address);
    Q_INVOKABLE void clearHistory();
    Q_INVOKABLE bool isValidAddress(const QString &address) const;
    Q_INVOKABLE void removeFromHistory(const QString &address);
    Q_INVOKABLE int getHistorySize() const;

    // Properties for QML
    Q_PROPERTY(QStringList history READ getHistory NOTIFY sigHistoryChanged)
    Q_PROPERTY(int historySize READ getHistorySize NOTIFY sigHistoryChanged)

signals:
    void sigHistoryChanged();
    void sigHistoryIsEmpty();

private:
    void loadHistory();
    void saveHistory();
    bool isValidIPAddress(const QString &address) const;
    bool isValidDomainName(const QString &address) const;
    bool isValidPort(const QString &port) const;

private:
    QStringList m_history;
    QSettings *m_settings;
    static const int MAX_HISTORY_SIZE = 15;
    static const QString SETTINGS_KEY_HISTORY;
};

#endif // IPADDRESSHISTORYMANAGER_H 
