#ifndef DAPMODULECONSOLE_H
#define DAPMODULECONSOLE_H

#include <QObject>
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"
#include "models/generic/DapGenericModel.h"
#include "Models/Console/DapConsoleHistoryItem.h"

class DapModuleConsole : public DapAbstractModule
{
    Q_OBJECT
public:
    explicit DapModuleConsole(DapModulesController *parent);

    Q_INVOKABLE void runCommand(const QString &command);
    Q_INVOKABLE void clearModel();

    enum ConsoleMode{
        CLI_MODE = 0,
        TOOL_MODE = 1
    };

    ConsoleMode m_currentMode{ConsoleMode::CLI_MODE};

    Q_PROPERTY(int Mode READ Mode WRITE setMode NOTIFY ModeChanged)
    int Mode();
    void setMode(int mode);

    Q_PROPERTY(QString currentInputCommand      READ getCurrentInputCommand     WRITE setCurrentInputCommand)
    QString getCurrentInputCommand() { return m_currentInputCommand; }
    void setCurrentInputCommand(QString& command) { m_currentInputCommand = command; }

    Q_INVOKABLE void getHistoryCommand(int historySize);

    Q_PROPERTY(int historySize READ historySize WRITE setHistorySize)
    int historySize() const { return m_historySize; }
    void setHistorySize(int size) { m_historySize = size; }

private slots:
    void getAnswer(const QVariant &answer);
    void slotHistoryExecutedCmdReceived(const QVariant &commandData);
    
private:
    QString m_currentInputCommand;
    QVariantList model;

    const QString HISTORY_FILE_NAME = "/cmd_history.ini";
    int m_historySize {20};
    DapGenericModel<DapConsoleHistoryItem>* m_historyModel = nullptr;
    static QString normalizeQuery(const QString &str);

signals:
    void ModeChanged();
    void sigHistoryExecutedCmdReceived(const QVariant &commandData);
    void sigCommandSent(const QString &commandWithTime);
    void sigCommandCompleted();
    void sigHistoryListUpdated(const QVariantList &list);

public:
    DapGenericModel<DapConsoleHistoryItem>* historyModel() const { return m_historyModel; }
};

#endif // DAPMODULECONSOLE_H
