#ifndef DAPMODULECONSOLE_H
#define DAPMODULECONSOLE_H

#include <QObject>
#include "../DapAbstractModule.h"
#include "../DapModulesController.h"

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

private slots:
    void getAnswer(const QVariant &answer);
    void slotHistoryExecutedCmdReceived(const QVariant &commandData);
    
private:
    QString m_currentInputCommand;
    QVariantList model;

<<<<<<< HEAD
=======
    const QString HISTORY_FILE_NAME = "/cmd_history.ini";

>>>>>>> 34cd880df66518edb9d40fa91c43f47e712dcfd8
signals:
    void ModeChanged();
    void sigHistoryExecutedCmdReceived(const QVariant &commandData);
};

#endif // DAPMODULECONSOLE_H
