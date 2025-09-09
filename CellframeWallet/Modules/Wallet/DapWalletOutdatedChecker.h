#ifndef DAPWALLETOUTDATEDCHECKER_H
#define DAPWALLETOUTDATEDCHECKER_H

#include <QObject>
#include <QTimer>
#include <QVariantList>

class DapWalletOutdatedChecker : public QObject
{
    Q_OBJECT

public:
    explicit DapWalletOutdatedChecker(QObject *parent = nullptr);
    ~DapWalletOutdatedChecker();

    Q_INVOKABLE void checkWallets();
    Q_INVOKABLE void resetPopupShownFlag();
    Q_INVOKABLE void reshowPopupIfNeeded();

    // Static utility method for checking if signature is outdated
    static bool isSignatureOutdated(const QString &signature);

public slots:
    void onWalletsUpdated();

signals:
    void showPopupRequested(const QString &title, const QString &message, const QVariantList &wallets);

private:
    void checkWalletSignatures();
    bool isWalletOutdated(const QString &walletSign);

private:
    QVariantList m_outdatedWallets;
    QTimer *m_checkTimer = nullptr;
    bool m_hasShownPopup = false;
};

#endif // DAPWALLETOUTDATEDCHECKER_H
