<<<<<<< HEAD
#include "dap_events.h"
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
#else
#include <QSystemSemaphore>
#endif

#include "DapLogHandler.h"

#include "DapApplication.h"
#include "DapGuiApplication.h"
#include "ShutdownManager.h"
#include <signal.h>

#include "DapLogger.h"
#include "DapLogHandler.h"
#include "DapWalletPathDefines.h"
#include "ConfigData/ConfigDataManger.h"

#ifdef Q_OS_WIN
#include "registry.h"
#endif

extern "C" {
#include "dap_client_http.h"
}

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

#ifndef Q_OS_ANDROID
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
        [&mainApp, &guiApp]() {
            // Stop all background operations
            if (mainApp) {
                // dap_events_deinit(); // TODO: bug - doon't work
                mainApp->stopServices();
                mainApp->clearData();
            }
            
            // Controlled cleanup to avoid PCRE2 segfault
            try {
                mainApp.reset();
                guiApp.reset();
            } catch (...) {
                // Ignore cleanup exceptions - we're exiting anyway
            }
            
            qInfo() << "[Shutdown] Application stopped successfully";
            std::exit(0);
        },
        3000 // 3 seconds timeout
    );


    int result = guiApp->exec();
    
    // Start graceful shutdown process
    shutdownManager->initiateShutdown(result);
    
    // This should never be reached (std::exit called in shutdown handler)
    return result;
}

#ifndef Q_OS_ANDROID
bool SingleApplicationTest(const QString &appName)
{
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
}
#endif

void createDapLogger()
{
    dap_log_set_external_output(LOGGER_OUTPUT_STDOUT, nullptr);
    auto *dapLogger = new DapLogger(QApplication::instance(), "GUI", 10, TypeLogCleaning::FULL_FILE_SIZE, Dap::WalletDefines::WalletStorage::LOG_PATH);
    QString logPath = dapLogger->getPathToFile();

#if defined(QT_DEBUG) && defined(ANDROID)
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
=======
#include "dap_events.h"
#include <QApplication>
#include <QGuiApplication>
#include <QQuickStyle>
#include <QSharedMemory>
#include <QScreen>
#include <QMessageBox>
#include <memory>

#ifdef Q_OS_ANDROID
#include <QtCore>
#include <android/log.h>
#else
#include <QSystemSemaphore>
#endif

#include "DapLogHandler.h"

#include "DapApplication.h"
#include "DapGuiApplication.h"
#include <signal.h>

#include "DapLogger.h"
#include "DapLogHandler.h"
#include "DapWalletPathDefines.h"
#include "ConfigData/ConfigDataManger.h"

#ifdef Q_OS_WIN
#include "registry.h"
#endif

bool SingleApplicationTest(const QString &appName);
void createDapLogger();

extern "C" {
#include "dap_client_http.h"
}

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

    std::unique_ptr<DapGuiApplication> guiApp = std::make_unique<DapGuiApplication>(argc, argv);

#ifndef Q_OS_ANDROID
    if (!SingleApplicationTest(DAP_BRAND)) {
        return 1;
    }
#endif

    createDapLogger();
    dap_events_init(1, 0);
    dap_events_start();
    dap_client_http_set_params(20000, 60000, 8192);

    ConfigDataManger().migrateNativeToFile();
    std::unique_ptr<DapApplication> mainApp = std::make_unique<DapApplication>();

    mainApp->setCountRestart(0);
    mainApp->setGuiApp(guiApp.get());
    guiApp->initEngine();

    int result = guiApp->exec();
    QApplication::instance()->quit();
    guiApp.reset();
    mainApp.reset();
    return result;
}

#ifndef Q_OS_ANDROID
bool SingleApplicationTest(const QString &appName)
{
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
}
#endif

void createDapLogger()
{
    dap_log_set_external_output(LOGGER_OUTPUT_STDOUT, nullptr);
    auto *dapLogger = new DapLogger(QApplication::instance(), "GUI", 10, TypeLogCleaning::FULL_FILE_SIZE, Dap::WalletDefines::WalletStorage::LOG_PATH);
    QString logPath = dapLogger->getPathToFile();

#if defined(QT_DEBUG) && defined(ANDROID)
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
>>>>>>> 54c0f3342c630a677d7bcba7fae676a3ad576bdc
