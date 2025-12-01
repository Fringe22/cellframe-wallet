#ifndef DAPWALLETOUTDATEDCHECKER_H
#define DAPWALLETOUTDATEDCHECKER_H

#include "WalletsManager/DapWalletsManager.h"
#include <QObject>
#include <QTimer>
#include <QVariantList>

class DapModulesController;

class DapWalletOutdatedChecker : public QObject
{
    Q_OBJECT

public:
    explicit DapWalletOutdatedChecker(DapModulesController *parent);
    ~DapWalletOutdatedChecker();

    Q_INVOKABLE void checkWallets();
    Q_INVOKABLE void resetPopupShownFlag();
    Q_INVOKABLE void reshowPopupIfNeeded();
    Q_INVOKABLE void reshowPopup();
    Q_INVOKABLE void windowClosed();

public slots:
    void walletsUpdatedSlot();

signals:
    void showPopupRequested(const QString &title, const QString &message, const QVariantList &wallets);

private:
    void checkWalletSignatures();
    void showPopup();

    DapWalletsManager *getWalletManager() const;
private:
    QVariantList m_outdatedWallets;
    bool m_hasShownPopup = false;
    bool m_isWindowClosed = false;
    DapModulesController *m_controller = nullptr;
};

#endif // DAPWALLETOUTDATEDCHECKER_H
