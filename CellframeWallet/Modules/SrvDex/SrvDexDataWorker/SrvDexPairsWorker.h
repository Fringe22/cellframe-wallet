#ifndef SRVDEXPAIRSWORKER_H
#define SRVDEXPAIRSWORKER_H

#include <QObject>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonDocument>
#include <QStringList>

#include "Models/SrvDexModel/SrvDexModels.h"

/**
 * @brief Worker class for managing SrvDex trading pairs
 * 
 * Handles pairs data from DapGetSrvDexPairsCommand and provides
 * data to QML through SrvDexPairModel.
 */
class SrvDexPairsWorker : public QObject
{
    Q_OBJECT

    Q_PROPERTY(int currentPairIndex READ currentPairIndex WRITE setCurrentPairIndex NOTIFY currentPairIndexChanged)
    Q_PROPERTY(QString baseToken READ baseToken NOTIFY currentPairChanged)
    Q_PROPERTY(QString quoteToken READ quoteToken NOTIFY currentPairChanged)
    Q_PROPERTY(QString network READ network NOTIFY currentPairChanged)
    Q_PROPERTY(QString displayText READ displayText NOTIFY currentPairChanged)
    Q_PROPERTY(QString feeAmount READ feeAmount NOTIFY currentPairChanged)
    Q_PROPERTY(QString feeTicker READ feeTicker NOTIFY currentPairChanged)
    Q_PROPERTY(QString feeType READ feeType NOTIFY currentPairChanged)
    Q_PROPERTY(int pairsCount READ pairsCount NOTIFY pairsCountChanged)

public:
    explicit SrvDexPairsWorker(QQmlContext *context, QObject *parent = nullptr);
    ~SrvDexPairsWorker();

    /**
     * @brief Update pairs model from JSON response
     * @param json JSON data from DapGetSrvDexPairsCommand
     * 
     * Expected format:
     * {
     *   "result": {
     *     "raiden": {
     *       "pairs": [
     *         { "base_token": "CELL", "quote_token": "tCELL", "fee": {...} }
     *       ],
     *       "count": 1
     *     }
     *   }
     * }
     */
    Q_INVOKABLE void updateFromJson(const QByteArray &json);

    /**
     * @brief Set current pair by base/quote/network
     */
    Q_INVOKABLE void setCurrentPair(const QString &baseToken, 
                                    const QString &quoteToken, 
                                    const QString &network);

    /**
     * @brief Get all unique tokens from all pairs for current network filter
     * @return List of unique token names
     */
    Q_INVOKABLE QStringList getAllTokens() const;

    /**
     * @brief Get tokens that can form a pair with the specified token
     * @param token Token to find compatible pairs for
     * @return List of compatible token names
     */
    Q_INVOKABLE QStringList getCompatibleTokens(const QString &token) const;

    /**
     * @brief Get pair model for QML binding
     */
    SrvDexPairModel* pairsModel() const { return m_pairsModel; }

    // Property getters
    int currentPairIndex() const { return m_currentPairIndex; }
    QString baseToken() const { return m_currentPair.baseToken; }
    QString quoteToken() const { return m_currentPair.quoteToken; }
    QString network() const { return m_currentPair.network; }
    QString displayText() const { return m_currentPair.displayText; }
    QString feeAmount() const { return m_currentPair.feeAmount; }
    QString feeTicker() const { return m_currentPair.feeTicker; }
    QString feeType() const { return m_currentPair.feeType; }
    int pairsCount() const { return m_pairsModel->size(); }

public slots:
    void setCurrentPairIndex(int index);
    void clear();
    void clearCurrentPair();

signals:
    void currentPairIndexChanged(int index);
    void currentPairChanged();
    void pairsCountChanged();
    void pairsUpdated();

private:
    void parsePairsFromNetwork(const QString &networkName, const QJsonObject &networkData);
    void updateCurrentPairFromIndex();
    int findPairIndex(const QString &baseToken, const QString &quoteToken, const QString &network) const;

private:
    QQmlContext *m_context;
    SrvDexPairModel *m_pairsModel;
    SrvDexPairItem m_currentPair;
    int m_currentPairIndex;
};

#endif // SRVDEXPAIRSWORKER_H












