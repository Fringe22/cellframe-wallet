#include <QApplication>
#include <QGuiApplication>
#include <QQuickStyle>
#include <QSharedMemory>
#include <QScreen>
#include <QMessageBox>

#include <memory>
#include <cstdlib>
#include <QThread>
#include <QTimer>
#include <QThreadPool>

#ifdef Q_OS_ANDROID
#include <QtCore>
#include <android/log.h>
#include <QtWebView/QtWebView>
#else
#include <QSystemSemaphore>
#endif

#ifdef Q_OS_IOS
#include <QtWebView/QtWebView>
#endif

#include "DapLogHandler.h"

#include "DapApplication.h"
#include "DapGuiApplication.h"
#include "ShutdownManager.h"
#include <signal.h>

extern "C" {
#include "dap_events.h"
#include "dap_proc_thread.h"
}
#include "DapLogger.h"
#include "DapLogHandler.h"
#include "DapWalletPathDefines.h"
#include "ConfigData/ConfigDataManger.h"

#ifdef Q_OS_WIN
#include "registry.h"
#endif

#ifdef Q_OS_MACOS
#include <QProcess>
#include <sys/signal.h>
#endif

extern "C" {
#include "dap_client_http.h"
}

static DapGuiApplication* g_guiApp = nullptr;

bool SingleApplicationTest(const QString &appName);
void createDapLogger();

#ifdef Q_OS_LINUX
void blocksignal(int signal_to_block /* i.e. SIGPIPE */ )
{
    sigset_t set;
    sigset_t old_state;

    sigprocmask(SIG_BLOCK, NULL, &old_state);

    set = old_state;
    sigaddset(&set, signal_to_block);

    sigprocmask(SIG_BLOCK, &set, NULL);
}
#endif

int main(int argc, char *argv[])
{
#if QT_VERSION < QT_VERSION_CHECK(6, 0, 0)
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
#endif

#ifdef Q_OS_LINUX
    blocksignal(SIGPIPE);
#endif

    // Initialize QtWebView before QGuiApplication (required for mobile platforms)
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    QtWebView::initialize();
#endif

    QApplication::setAttribute(Qt::AA_ForceRasterWidgets);
    QApplication::setHighDpiScaleFactorRoundingPolicy(Qt::HighDpiScaleFactorRoundingPolicy::PassThrough);

#ifdef Q_OS_ANDROID
    QApplication::setAttribute(Qt::AA_UseSoftwareOpenGL);
#else
    QQuickStyle::setStyle("Fusion");
#endif

    QCoreApplication::setOrganizationName("Cellframe Network");
    QCoreApplication::setOrganizationDomain("cellframe.net");
    QCoreApplication::setApplicationName(DAP_BRAND);

    // #ifdef QT_DEBUG
    //     qputenv("QML_IMPORT_TRACE", "1");
    // #endif

    // Use smart pointers with explicit reset() for controlled cleanup before std::exit()
    std::unique_ptr<DapGuiApplication> guiApp = std::make_unique<DapGuiApplication>(argc, argv);

    // Set global pointer for signal handling
    g_guiApp = guiApp.get();

    // Connect to QApplication::aboutToQuit signal with re-entrancy guard
    QObject::connect(guiApp.get(), &QApplication::aboutToQuit, []() {
        static bool alreadyCalled = false;
        if (alreadyCalled)
        {
            return; // Prevent recursive calls
        }
        alreadyCalled = true;      
        qInfo() << "[SignalHandler] QApplication::aboutToQuit received";
        if (g_guiApp)
        {
            emit g_guiApp->closeApp();
            // Give time for cleanup without processEvents() to avoid recursion
            QThread::msleep(300);
        }
    });

#if !defined(Q_OS_ANDROID) && !defined(Q_OS_IOS)
    if (!SingleApplicationTest(DAP_BRAND)) {
        guiApp.reset(); // Clean exit case
        return 1;
    }
#endif

    createDapLogger();
    dap_events_init(1, 0);

    // Set HTTP client parameters before any usage
    dap_client_http_set_params(20000, 60000, 8192); // 20s connect, 60s read timeout, 8KB streaming threshold

    dap_events_start();


    ConfigDataManger().migrateNativeToFile();
    std::unique_ptr<DapApplication> mainApp = std::make_unique<DapApplication>();

    mainApp->setCountRestart(0);
    mainApp->setGuiApp(guiApp.get());
    guiApp->initEngine();

    // Register shutdown handlers BEFORE running the application
    ShutdownManager* shutdownManager = ShutdownManager::instance();

    // Setup shutdown checker for HTTP client integration (dependency injection)
    CellframeNodeHttpClient::setShutdownChecker([shutdownManager]() {
        return shutdownManager->isShuttingDown();
    });

    // Phase 1: STOPPING_SERVICES - Stop all systems and exit cleanly
    shutdownManager->registerShutdownHandler(
        ShutdownManager::ShutdownPhase::STOPPING_SERVICES,
        "Stop Application Services",
        [&mainApp, &guiApp]()
        {
            // Stop DAP SDK event system FIRST - abort all pending HTTP requests
            qInfo() << "[Shutdown] Calling dap_events_stop_all()...";
            dap_events_stop_all();
            qInfo() << "[Shutdown] DAP events stopped, stopping proc threads...";
            dap_proc_thread_deinit();
            qInfo() << "[Shutdown] Proc threads stopped";

            // Stop HTTP client operations
            if (mainApp)
            {
                mainApp->stopServices();
            }

            // Exit immediately - skip Qt object cleanup to avoid hanging in destructors
            // All process memory will be freed by the OS on exit anyway
            qInfo() << "[Shutdown] Application stopped successfully";

            // Use std::_Exit() instead of std::exit() to skip static destructors.
            // The static QThreadPool in DapTaskRunner::threadPool() destructor calls
            // waitForDone(-1) which hangs if tasks are still running.
            std::_Exit(0);
        },
        3000 // 3 seconds timeout
        );


    int result = guiApp->exec();

    // Start graceful shutdown after application loop ends
    if (shutdownManager) {
        qInfo() << "Starting graceful shutdown from main()";
        shutdownManager->initiateShutdown(result);
    }
    
    return result;
}

bool SingleApplicationTest(const QString &appName)
{
#ifdef Q_OS_MACOS
    // On macOS, check if another instance of our app is running
    QProcess ps;
    ps.start("pgrep", QStringList() << appName);
    if (ps.waitForFinished(1000)) {
        QString output = QString::fromLocal8Bit(ps.readAllStandardOutput()).trimmed();
        if (!output.isEmpty()) {
            QStringList pids = output.split('\n');
            QString currentPid = QString::number(QApplication::applicationPid());
            for (const QString &pid : pids) {
                if (pid.trimmed() != currentPid) {
                    qDebug() << "Found another instance with PID:" << pid.trimmed();
                    QMessageBox::warning(nullptr, QObject::tr("Warning"),
                                         QObject::tr("The application '%1' is already running.").arg(appName));
                    return false;
                }
            }
        }
    }
    return true; // No other instance found
#else
    static QSystemSemaphore semaphore("<" + appName + " uniq semaphore id>", 1);
    semaphore.acquire();

#ifndef Q_OS_WIN32
    QSharedMemory nixFixSharedMemory("<" + appName + " uniq memory id>");
    if (nixFixSharedMemory.attach()) {
        nixFixSharedMemory.detach();
    }
#endif

    static QSharedMemory sharedMemory("<" + appName + " uniq memory id>");
    bool isRunning = sharedMemory.attach();
    if (!isRunning) {
        sharedMemory.create(1);
    }

    semaphore.release();

    if (isRunning) {
        QMessageBox::warning(nullptr, QObject::tr("Warning"),
                             QObject::tr("The application '%1' is already running.").arg(appName));
        return false;
    }

    return true;
#endif
}

void createDapLogger()
{
    //setvbuf(stdout, NULL, _IOLBF, 0);
    dap_log_set_external_output(LOGGER_OUTPUT_STDOUT, nullptr);
    auto *dapLogger = new DapLogger(QApplication::instance(), "GUI", 10, TypeLogCleaning::FULL_FILE_SIZE, Dap::WalletDefines::WalletStorage::LOG_PATH, DAP_BRAND);
    QString logPath = dapLogger->getPathToFile();

#if defined(QT_DEBUG) && defined(Q_OS_ANDROID)
    auto *logHandlerGui = new DapLogHandler(logPath, QApplication::instance());
    QObject::connect(logHandlerGui, &DapLogHandler::logChanged, [logHandlerGui]() {
        for (const QString &msg : logHandlerGui->request()) {
#ifdef ANDROID
            __android_log_print(ANDROID_LOG_DEBUG, DAP_BRAND "*** Gui ***", "%s\n", qPrintable(msg));
#else
            std::cout << ":=== Srv ===" << qPrintable(msg) << "\n";
#endif
        }
    });
#endif

#ifdef QT_DEBUG
            logPath = DapLogger::currentLogFilePath(DAP_BRAND, "GUI");
    auto *serviceLogHandler = new DapLogHandler(logPath, QApplication::instance());
    QObject::connect(serviceLogHandler, &DapLogHandler::logChanged, [serviceLogHandler]() {
        for (const QString &msg : serviceLogHandler->request()) {
#ifdef ANDROID
            __android_log_print(ANDROID_LOG_DEBUG, DAP_BRAND "=== Srv ===", "%s\n", qPrintable(msg));
#else
            std::cout << "=== Srv ===" << qPrintable(msg) << "\n";
#endif
        }
    });
#endif
}
