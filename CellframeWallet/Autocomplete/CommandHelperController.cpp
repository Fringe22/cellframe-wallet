#include "CommandHelperController.h"
#include <QJsonDocument>
#include <QJsonObject>
#include "handlers/Dispatcher/AppCommandRunner.h"

CommandHelperController::CommandHelperController(DapServiceController* serviceController, QObject *parent)
    : QObject{parent}
    , s_serviceCtrl(serviceController)
    , m_helpController(new HelpDictionaryController())

{
    loadDictionary();
    loadData();

}

void CommandHelperController::tryListGetting(const QString& text, int cursorPosition)
{
    emit helpListGeted(m_helpController->getHelpList(text, cursorPosition));
}

void CommandHelperController::rcvDictionarySlot(const QVariant &rcvData)
{
    QJsonDocument data;
    QByteArray byteData = QByteArray::fromHex(rcvData.toByteArray());
    QDataStream streamer(&byteData, QIODevice::ReadOnly);
    streamer >> data;

    if(!data.isEmpty())
    {
        QJsonObject mainObject = data.object();
        if(mainObject.contains("head") && mainObject.contains("data"))
        {
            if(mainObject["head"] == "dictionary")
            {
                QString version = mainObject["version"].toString();
                if(version != m_helpController->getNodeVersion())
                {
                    m_helpController->setNodeVersion(version);
                    m_helpController->setDictionary(std::move(mainObject["data"].toObject()));
                }
            }
            else if(mainObject["head"] == "data")
            {
                m_helpController->setData(std::move(mainObject["data"].toObject()));
            }
            else
            {
                qWarning() << "The structure of the response from the service has changed, it is not possible to load the dictionary";
            }
        }
    }
    else
    {
        qWarning() << "An unexpected response was received";
    }
}

void CommandHelperController::loadNewDictionary()
{
    QVariantMap request = {{"action", "getNewDictionary"}};
    AppCommandRunner::runSystem("DapDictionaryCommand", request, this, &CommandHelperController::rcvDictionarySlot);
}

void CommandHelperController::loadDictionary()
{
    QVariantMap request = {{"action", "getDictionary"}};
    AppCommandRunner::runSystem("DapDictionaryCommand", request, this, &CommandHelperController::rcvDictionarySlot);
}

void CommandHelperController::loadData()
{
    QVariantMap request = {{"action", "getData"}};
    AppCommandRunner::runSystem("DapDictionaryCommand", request, this, &CommandHelperController::rcvDictionarySlot);
}

CommandHelperController::~CommandHelperController()
{
    delete m_helpController;
}

bool CommandHelperController::isDictionary()
{
    return m_helpController->isDictionary();
}
