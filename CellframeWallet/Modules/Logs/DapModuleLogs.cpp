#include "DapModuleLogs.h"

#include <QDebug>
#include <QRegularExpression>
#include "loginfo.h"
#include "qqmlcontext.h"
#include "DapWalletPathDefines.h"
#include "handlers/Dispatcher/AppCommandRunner.h"
#if defined (Q_OS_MACOS)
#include "dap_common.h"
#endif

#ifdef Q_OS_WIN
#include "registry.h"
#endif

static DapLogsModel *s_logModel = DapLogsModel::global();

DapModuleLog::DapModuleLog(DapModulesController *parent)
    : DapAbstractModule(parent)
    , m_logReader(new DapLogsReader(this))
    , m_timerCheckLogFile(new QTimer())
{
    m_modulesCtrl->getAppEngine()->rootContext()->setContextProperty("logModel", s_logModel);

    connect(m_logReader, &DapLogsReader::sigLogUpdated, [this] {
        updateModel();
    });

    // connect(s_serviceCtrl, &DapServiceController::exportLogs, [this] (const QVariant& rcvData)
    // {
    //     emit logsExported(rcvData.toBool());
    // });

    connect(m_timerCheckLogFile, &QTimer::timeout, this, &DapModuleLog::checkLogFiles);

    m_configLog.first = LogType::GuiLog;
    m_configLog.second = getLogPath(m_configLog.first);
}

DapModuleLog::~DapModuleLog()
{
    delete m_logReader;
    delete m_timerCheckLogFile;
}

DapModuleLog::LogType DapModuleLog::convertStringToType(QString typeStr)
{
    if(typeStr == "Node")
        return LogType::NodeLog;
    else if(typeStr == "GUI")
        return LogType::GuiLog;
    else {
        qWarning()<<"Unknown log type. Return default - GUI";
        return LogType::GuiLog;
    }
}

void DapModuleLog::setStatusProcessing(bool status)
{
    if(status)
    {
        m_logReader->setLogType(m_configLog.second);
        m_timerCheckLogFile->start(TIMEOUT_CHECK_FILE);
        m_logReader->setStatusUpdate(true);
    }
    else
    {
        m_timerCheckLogFile->stop();
        m_logReader->setStatusUpdate(false);
        setDataIsLoad(false);
    }
}

bool DapModuleLog::flagLogUpdate()
{
    return m_flagLogUpdate;
}

void DapModuleLog::setFlagLogUpdate(bool flag)
{
    if(m_flagLogUpdate == flag)
        return;

    m_flagLogUpdate = flag;
    m_logReader->setStatusUpdate(flag);
    emit flagLogUpdateChanged();
}

QString DapModuleLog::getCurentTypeString()
{
    QString typeString;
    switch (m_configLog.first) {
    case LogType::NodeLog:
        typeString = "Node";
        break;
    case LogType::GuiLog:
        typeString = "GUI";
        break;
    default:
        break;
    }

    return typeString;
}

void DapModuleLog::exportLog(QString newPath, QString typeStr, QString period)
{
#ifdef Q_OS_WIN
    if(newPath[0] == '/' || newPath[0] == '\\' )
            newPath.remove(0,1);
#endif
//    qDebug()<< newPath << type << period;
    QString originPath = getLogPath(convertStringToType(typeStr));
    QVariantMap exportRequest = {
        {"origin_path", originPath},
        {"new_path", newPath},
        {"period", period}
    };
    QPointer<DapModuleLog> self = this;
    AppCommandRunner::runUI("DapExportLogCommand", exportRequest,
        [self](const QVariant& rcvData) { if(self) emit self->logsExported(rcvData.toBool()); });
    s_serviceCtrl->requestToService("DapExportLogCommand",QStringList()
                                    <<QString(originPath)
                                    <<QString(newPath)
                                    <<QString(period));
}

void DapModuleLog::selectLog(const QString &name)
{
    setDataIsLoad(false);

    s_logModel->clear();

    if (name == "Node")
        m_configLog.first = LogType::NodeLog;
    if (name == "GUI")
        m_configLog.first = LogType::GuiLog;

    m_configLog.second = getLogPath(m_configLog.first);
    m_lastPath = m_configLog.second;
    m_logReader->setLogType(m_configLog.second);

    emit currentTypeChanged();
}

QString DapModuleLog::getLogPath(LogType type)
{
    QString path;
    switch (type) {
    case LogType::NodeLog:
        path = getLogFileName(getNodeLogPath(), type);
        break;
    case LogType::GuiLog:
        path = getLogFileName(getBrandLogPath(), type);
        break;
    default:
        break;
    }
    return path;
}

QString DapModuleLog::getLogFileName(QString folder, LogType type)
{
    QDir currentFolder(folder);

    currentFolder.setFilter(QDir::Files | QDir::NoSymLinks );
    currentFolder.setSorting( QDir::Name );

    QFileInfoList folderitems(currentFolder.entryInfoList());

    QString prefixFileName = type == LogType::NodeLog    ? "cellframe-node"
                                                           : "Cellframe-WalletGUI";

    QDateTime maxData;
    QString resuiltFileName = "";

    for(QFileInfo file: std::as_const(folderitems))
    {
        if(file.fileName().contains(prefixFileName))
        {
            if(maxData < file.lastModified())
            {
                maxData = file.lastModified();
                resuiltFileName = file.filePath();
            }
        }
    }

    return resuiltFileName;
}

QString DapModuleLog::getLineText(qint64 index)
{

//    const QStringList &lines = currentLog->getLines();

    if (index < 0 || index >= s_logModel->size())
        return QString();
    else
    {
        DapLogsModel::Item itm = s_logModel->at(index);
        QString res = QString(itm.date + " " + itm.time + " " +
                              itm.type + " " + itm.file + " " + itm.info);
        return res;
    }
    return QString();
}

QString DapModuleLog::getNodeLogPath()
{
    return QString::fromStdString(Dap::UiSdkDefines::CellframeNode::LOG_PATH);
}

QString DapModuleLog::getBrandLogPath()
{
    return Dap::WalletDefines::WalletStorage::LOG_PATH;
}

DapLogsModel::Item DapModuleLog::parseLine(const QString &line)
{
    // Fix: replace null bytes with spaces (log format uses null padding)
    // then trim whitespace/newlines
    QString cleanedLine = line;
    cleanedLine.replace(QChar('\0'), ' ');
    QString trimmedLine = cleanedLine.trimmed();
    
    QRegularExpression regex(
        R"(^\[(\d{2}[\/\.]\d{2}[\/\.](?:\d{2}|\d{4}))-(\d{2}:\d{2}:\d{2})\]\s+\[\s*(\*|[A-Z]{3})\s*\]\s+\[([^\]]*)\](.*))");
    QRegularExpressionMatch match = regex.match(trimmedLine);

    if(!match.hasMatch())
    {
        return DapLogsModel::Item();
    }

    DapLogsModel::Item item;
    item.type = match.captured(3);
    item.info = match.captured(5).trimmed();
    item.file = match.captured(4);
    item.time = match.captured(2);
    item.isFilled = true;
    QString date = match.captured(1);

    QRegularExpression regexDate(R"(^(\d{2})[\/\.](\d{2})[\/\.](\d{2}|\d{4})$)");
    match = regexDate.match(date);

    if (match.hasMatch()) {
        QString sep = date.contains('/') ? "/" : ".";
        QString part1 = match.captured(1);
        QString part2 = match.captured(2);
        QString part3 = match.captured(3);

        QString year = part3.length() == 2 ? "20" + part3 : part3;
        QString month;
        QString day;

        if (sep == "/") {
            // MM/DD/YY
            month = part1;
            day = part2;
        } else {
            // DD.MM.YYYY
            day = part1;
            month = part2;
        }

        item.date = year + "-" + month + "-" + day;
    }
    else
    {
        item.date = date;
    }

    return item;
}

void DapModuleLog::updateModel()
{
    const QStringList &lines = m_logReader->getLogList();

//    qDebug() << "DapModuleLog::outModel";
    if(s_logModel->size() > lines.count())
        s_logModel->clear();


    for (int i = 0; i < lines.count(); i++)
    {
        DapLogsModel::Item itm = parseLine(lines[i]);

        if(!itm.isFilled)
            continue;

        if(s_logModel->isEmpty() || (lines.count() > s_logModel->size() && i >= s_logModel->size()))
            s_logModel->add(itm);
        else
            s_logModel->set(i,itm);
    }

    if(m_logReader->getPath().isEmpty())
    {
        QString path = getLogPath(m_configLog.first);
        m_lastPath = path;
        m_logReader->setPath(std::move(path));
    }


    setDataIsLoad(true);
}

void DapModuleLog::checkLogFiles()
{
    QString path = getLogPath(m_configLog.first);
    if(m_lastPath != path)
    {
        m_lastPath = path;
        m_logReader->setPath(std::move(path));
    }
}
