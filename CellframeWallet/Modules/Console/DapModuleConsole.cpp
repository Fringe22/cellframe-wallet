#include "NodeGlobals.h"
#include "DapModuleConsole.h"

#include "handlers/Dispatcher/AppCommandRunner.h"
#include "consoleitem.h"
#include "qqmlcontext.h"
#include "models/generic/DapGenericModelImpl.h"
#include <QDateTime>
#include <QRegularExpression>
#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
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

  m_historyModel = new DapGenericModel<DapConsoleHistoryItem>(this);
  m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
      "consoleHistoryModel", m_historyModel);
}

static QString sanitizeSensitive(const QString &command)
{
  QStringList tokens = command.split(QRegularExpression("\\s+"), Qt::SkipEmptyParts);
  for (int i = 0; i < tokens.size(); ++i)
  {
    const QString tokenLower = tokens.at(i).toLower();
    if (tokenLower.startsWith("-") && tokenLower.contains("password"))
    {
      if (i + 1 < tokens.size())
      {
        tokens[i + 1] = "<hidden>";
      }
    }
  }
  return tokens.join(' ');
}

QString DapModuleConsole::normalizeQuery(const QString &str)
{
  QString s = str;
  s = s.trimmed();
  s = s.simplified(); // collapse whitespace
  return s;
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

  AppCommandRunner::runUI("DapRunCmdCommand", request, this, &DapModuleConsole::getAnswer);

  const QString sanitized = sanitizeSensitive(command);
  const QString timeStr = QDateTime::currentDateTime().toString("dd.MM.yy - hh:mm:ss");
  const QString commandWithTime = "[" + timeStr + "] " + sanitized;
  emit sigCommandSent(commandWithTime);

  // Update in-memory history model immediately (deduplicate by normalized query)
  if (m_historyModel)
  {
    DapConsoleHistoryItem item;
    item.query = normalizeQuery(sanitized);
    item.datetime = timeStr;

    // Remove duplicates by field "query"
    m_historyModel->removeItemsByField("query", item.query);
    m_historyModel->insertAtBeginning(item);

    // Enforce size limit
    if (m_historyModel->count() > m_historySize)
    {
      m_historyModel->remove(m_historyModel->count() - 1);
    }
  }

  QVariantMap historyRequest = request;
  historyRequest.insert(Dap::KeysParam::COMMAND_KEY, sanitized);
  historyRequest.insert(Dap::KeysParam::PATH, Dap::WalletDefines::WalletStorage::DATA_PATH + HISTORY_FILE_NAME);
  AppCommandRunner::runUI("DapSaveHistoryExecutedCmdCommand", historyRequest);
}

void DapModuleConsole::getAnswer(const QVariant &answer)
{
  QString command;
  QString response;

  QByteArray raw = answer.toByteArray();
  if(!raw.isEmpty())
  {
    QJsonDocument doc = QJsonDocument::fromJson(raw);
    if(doc.isArray())
    {
      QJsonArray arr = doc.array();
      if(arr.size() >= 2)
      {
        command = arr.at(0).toString();
        response = arr.at(1).toString();
      }
    }
  }

  if(command.isEmpty() && response.isEmpty())
  {
    emit sigCommandCompleted();
    return;
  }

  model << QVariant::fromValue(ConsoleInfo(command, response));

  m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty(
      "modelConsoleCommand", model);

  emit sigCommandCompleted();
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
  AppCommandRunner::runUI("DapGetHistoryExecutedCmdCommand", request, this, &DapModuleConsole::slotHistoryExecutedCmdReceived);
}

void DapModuleConsole::slotHistoryExecutedCmdReceived(const QVariant &commandData)
{
  const QString json = commandData.toString();
  QJsonParseError err;
  const QJsonDocument doc = QJsonDocument::fromJson(json.toUtf8(), &err);
  if (err.error != QJsonParseError::NoError || !doc.isObject())
    return;

  const QJsonArray arr = doc.object().value("result").toArray();

  struct ParsedItem { QString query; QString datetime; QDateTime dt; };
  QList<ParsedItem> parsed;

  static const QRegularExpression re(
      "^\\[(\\d{2}\\.\\d{2}\\.\\d{2})\\s-\\s(\\d{2}:\\d{2}:\\d{2})\\]\\s(.*)$");

  parsed.reserve(arr.size());
  for (const QJsonValue &val : arr)
  {
    const QString line = val.toString();
    const QRegularExpressionMatch m = re.match(line);
    ParsedItem p;
    if (m.hasMatch())
    {
      p.datetime = m.captured(1) + " - " + m.captured(2);
      p.query = normalizeQuery(m.captured(3));
      p.dt = QDateTime::fromString(p.datetime, "dd.MM.yy - hh:mm:ss");
    }
    else
    {
      p.datetime = QStringLiteral("undefined");
      p.query = normalizeQuery(line);
      p.dt = QDateTime();
    }
    parsed.append(p);
  }

  // Sort by datetime desc (most recent first)
  std::sort(parsed.begin(), parsed.end(), [](const ParsedItem &a, const ParsedItem &b) {
    return a.dt > b.dt;
  });

  // Deduplicate by query, keeping the first (newest)
  QSet<QString> seen;
  QList<DapConsoleHistoryItem> items;
  for (const ParsedItem &p : parsed)
  {
    if (seen.contains(p.query))
      continue;
    seen.insert(p.query);
    DapConsoleHistoryItem it; it.query = p.query; it.datetime = p.datetime;
    items.append(it);
  }

  // Enforce size limit (keep newest subset)
  while (m_historySize < items.size())
    items.removeLast();

  m_historyModel->updateModel(items);
}
