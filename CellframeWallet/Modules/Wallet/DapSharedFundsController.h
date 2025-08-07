#ifndef DAPSHAREDFUNDSCONTROLLER_H
#define DAPSHAREDFUNDSCONTROLLER_H

#include <QObject>
#include <QVariantMap>
#include <QVariant>

class DapSharedFundsController : public QObject
{
    Q_OBJECT
public:
    explicit DapSharedFundsController(QObject *parent = nullptr);
    ~DapSharedFundsController();

    // Shared Funds Methods
    Q_INVOKABLE void sharedHold(const QVariantMap &args);
    Q_INVOKABLE void sharedRefill(const QVariantMap &args);
    Q_INVOKABLE void sharedTake(const QVariantMap &args);
    Q_INVOKABLE void sharedSign(const QVariantMap &args);
    Q_INVOKABLE void sharedInfo(const QVariantMap &args);
    Q_INVOKABLE void sharedList(const QVariantMap &args);

signals:
    // Shared Funds Signals
    void sigSharedHold(const QVariant &result);
    void sigSharedRefill(const QVariant &result);
    void sigSharedTake(const QVariant &result);
    void sigSharedSign(const QVariant &result);
    void sigSharedInfo(const QVariant &result);
    void sigSharedList(const QVariant &result);

private slots:
    // Shared Funds Response Slots
    void rcvSharedHold(const QVariant &rcvData);
    void rcvSharedRefill(const QVariant &rcvData);
    void rcvSharedTake(const QVariant &rcvData);
    void rcvSharedSign(const QVariant &rcvData);
    void rcvSharedInfo(const QVariant &rcvData);
    void rcvSharedList(const QVariant &rcvData);
};

#endif // DAPSHAREDFUNDSCONTROLLER_H