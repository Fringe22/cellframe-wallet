#ifndef COMMANDHELPERCONTROLLER_H
#define COMMANDHELPERCONTROLLER_H

#include <QObject>
#include <QJsonObject>
#include "autocomplete/HelpDictionaryController.h"
#include "autocomplete/HelpDictionaryServiceController.h"

class DapDataManager;

class CommandHelperController : public QObject
{
    Q_OBJECT
public:
    explicit CommandHelperController(DapDataManager* dataManager, QObject *parent = nullptr);
    ~CommandHelperController();

    bool isDictionary();

    void loadDictionary();
    void refreshData();

signals:
    void helpListGeted(const QStringList& list);

public slots:
    void tryListGetting(const QString& text, int cursorPosition);

private:
    void requestHelpDictionary();
    void onHelpDictionaryReceived(const QVariant& result);
    void collectData();

    HelpDictionaryController* m_helpController = nullptr;
    HelpDictionaryServiceController* m_dictionaryService = nullptr;
    DapDataManager* m_dataManager = nullptr;

    QJsonObject m_chainsData;
    QJsonObject m_mempoolTokensData;
    bool m_dictionaryRequested = false;
};

#endif // COMMANDHELPERCONTROLLER_H
