#include "DapModuleConsole.h"

#include "Factory/DapTaskRunner.h"
#include "consoleitem.h"
#include "qqmlcontext.h"
#include "handlers/Factory/DapTaskRunner.h"
#include <QDebug>
#include "DapWalletPathDefines.h"

DapModuleConsole::DapModuleConsole(DapModulesController *parent)
    : DapAbstractModule(parent)
{
    m_currentMode = (ConsoleMode)ConfigDataManger()
    .getSettings()
        ->value("ConsoleMode", 0)
        .toInt();
    // connect(s_serviceCtrl, &DapServiceController::cmdRunned, this,
    // &DapModuleConsole::getAnswer);
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
        "modelConsoleCommand", model);
}

void DapModuleConsole::runCommand(const QString &command)
{
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request = {
                           {Dap::KeysParam::COMMAND_KEY, command},
                           {Dap::KeysParam::IS_CONSOLE_KEY, true},
                           {Dap::KeysParam::CONSOLE_MODE_KEY, static_cast<int>(m_currentMode)},
                           {Dap::KeysParam::NODE_MODE_KEY, nodeMode},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()}};

    DapTaskRunner::run("DapRunCmdCommand", request, this,
                       &DapModuleConsole::getAnswer);

    if (!command.contains("-password"))
    {
        request.insert(Dap::KeysParam::PATH, Dap::WalletDefines::WalletStorage::DATA_PATH + HISTORY_FILE_NAME);

        DapTaskRunner::run("DapSaveHistoryExecutedCmdCommand", request, nullptr);
    }

}

void DapModuleConsole::getAnswer(const QVariant &answer)
{
    qDebug() << "DapModuleConsole::getAnswer " << answer;
    QVariantList list = answer.toList();

    if (list.size() < 2)
        return;

    // Store size and do additional checks for safety
    int listSize = list.size();
    if (listSize >= 2 && listSize > 1)
    {
        model << QVariant::fromValue(
            ConsoleInfo(list.at(0).toString(), list.at(1).toString()));

        m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
            "modelConsoleCommand", model);
    }
}

void DapModuleConsole::clearModel()
{
    model.clear();
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
        "modelConsoleCommand", model);
}

int DapModuleConsole::Mode()
{
    return (int)m_currentMode;
}

void DapModuleConsole::setMode(int mode)
{
    m_currentMode = (ConsoleMode)mode;
    ConfigDataManger().getSettings()->setValue("ConsoleMode", mode);

    emit ModeChanged();
}

void DapModuleConsole::getHistoryCommand(int historySize)
{
    QString nodeMode = DapNodeMode::getNodeMode() == DapNodeMode::NodeMode::LOCAL
                           ? Dap::NodeMode::LOCAL_MODE
                           : Dap::NodeMode::REMOTE_MODE;

    QVariantMap request = {{Dap::KeysParam::NODE_MODE_KEY, nodeMode},
                           {Dap::KeysParam::NODE_URL, DapNodeMode::getNodeUrl()},
                           {Dap::KeysParam::AMOUNT, historySize},
                           {Dap::KeysParam::PATH, Dap::WalletDefines::WalletStorage::DATA_PATH + HISTORY_FILE_NAME}};
    DapTaskRunner::run("DapGetHistoryExecutedCmdCommand", request, this,
                       &DapModuleConsole::slotHistoryExecutedCmdReceived);
}

void DapModuleConsole::slotHistoryExecutedCmdReceived(const QVariant &commandData)
{
    emit sigHistoryExecutedCmdReceived(commandData);
}
