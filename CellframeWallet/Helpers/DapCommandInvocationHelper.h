/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_COMMAND_INVOCATION_HELPER_H
#define DAP_COMMAND_INVOCATION_HELPER_H

#include "handlers/Dispatcher/AppCommandDispatcher.h"
#include <QPointer>

// ==================== UI Session Macros ====================
// For commands initiated by direct user interaction (Q_INVOKABLE methods)

/**
 * @brief Helper macro for executing commands from UI modules
 * 
 * Routes command through AppCommandDispatcher with UI session.
 * Dispatcher handles: permissions, quotas, history, routing.
 * 
 * Usage:
 *   RUN_UI_COMMAND("CommandName", params, callbackMethod);
 * 
 * @param cmd Command class name (e.g. "DapGetWalletInfoCommand")
 * @param params QVariantMap with command parameters
 * @param callback Member function name to call with result (without class prefix)
 */
#define RUN_UI_COMMAND(cmd, params, callback) \
    do { \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forUI(cmd, params, \
                [self](const QVariant& result) { \
                    if (self) self->callback(result); \
                })); \
    } while(0)

/**
 * @brief Helper macro for executing commands with lambda callback
 * 
 * Usage:
 *   RUN_UI_COMMAND_LAMBDA("CommandName", params, [this](const QVariant& r) { ... });
 * 
 * Note: Uses variadic args to support lambdas with comma-separated captures
 */
#define RUN_UI_COMMAND_LAMBDA(cmd, params, ...) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forUI(cmd, params, __VA_ARGS__)); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget commands (no callback)
 * 
 * Usage:
 *   RUN_UI_COMMAND_NO_CALLBACK("CommandName", params);
 */
#define RUN_UI_COMMAND_NO_CALLBACK(cmd, params) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forUI(cmd, params, nullptr)); \
    } while(0)

// ==================== System Session Macros ====================
// For commands initiated by timers, startup, background tasks

/**
 * @brief Helper macro for executing system commands (timers, startup, background)
 * 
 * Routes through dispatcher with System session.
 * 
 * Usage:
 *   RUN_SYSTEM_COMMAND("CommandName", params, callbackMethod);
 */
#define RUN_SYSTEM_COMMAND(cmd, params, callback) \
    do { \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSystem(cmd, params, \
                [self](const QVariant& result) { \
                    if (self) self->callback(result); \
                })); \
    } while(0)

/**
 * @brief Helper macro for system commands with lambda callback
 * Note: Uses variadic args to support lambdas with comma-separated captures
 */
#define RUN_SYSTEM_COMMAND_LAMBDA(cmd, params, ...) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSystem(cmd, params, __VA_ARGS__)); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget system commands (no callback)
 */
#define RUN_SYSTEM_COMMAND_NO_CALLBACK(cmd, params) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSystem(cmd, params, nullptr)); \
    } while(0)

// ==================== Explicit Session Macros ====================
// For commands where session is determined at runtime (Web3, programmatic calls)

/**
 * @brief Helper macro for executing commands with explicit session
 * 
 * Use when session source is determined at runtime:
 * - Web3 API calls (session passed from protocol)
 * - Programmatic calls from other modules
 * - Mixed-source modules that serve both UI and background operations
 * 
 * Usage:
 *   RUN_COMMAND_WITH_SESSION("CommandName", params, session, callbackMethod);
 * 
 * @param cmd Command class name
 * @param params QVariantMap with command parameters
 * @param sess IExecutionSession* - the session to use (MUST NOT be nullptr!)
 * @param callback Member function name to call with result
 */
#define RUN_COMMAND_WITH_SESSION(cmd, params, sess, callback) \
    do { \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSession(cmd, params, sess, \
                [self](const QVariant& result) { \
                    if (self) self->callback(result); \
                })); \
    } while(0)

/**
 * @brief Helper macro for executing commands with explicit session and lambda callback
 */
#define RUN_COMMAND_WITH_SESSION_LAMBDA(cmd, params, sess, ...) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSession(cmd, params, sess, __VA_ARGS__)); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget commands with explicit session
 */
#define RUN_COMMAND_WITH_SESSION_NO_CALLBACK(cmd, params, sess) \
    do { \
        CommandExecution::AppCommandDispatcher::instance()->dispatch( \
            CommandExecution::CommandRequest::forSession(cmd, params, sess, nullptr)); \
    } while(0)

#endif // DAP_COMMAND_INVOCATION_HELPER_H
