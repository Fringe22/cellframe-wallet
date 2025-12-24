/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef DAP_COMMAND_INVOCATION_HELPER_H
#define DAP_COMMAND_INVOCATION_HELPER_H

#include "handlers/Factory/DapTaskRunner.h"
#include "handlers/Factory/OperationContextBuilder.h"
#include "NodeGlobals.h"
#include <QPointer>

// ==================== UI Session Macros ====================
// For commands initiated by direct user interaction (Q_INVOKABLE methods)

/**
 * @brief Helper macro for executing commands from UI modules
 * 
 * Automatically creates OperationContext with UI session and executes
 * command via DapTaskRunner::runWithContext.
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
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withUISession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, \
            [self](const QVariant& result) { \
                if (self) self->callback(result); \
            }); \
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
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withUISession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, __VA_ARGS__); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget commands (no callback)
 * 
 * Usage:
 *   RUN_UI_COMMAND_NO_CALLBACK("CommandName", params);
 */
#define RUN_UI_COMMAND_NO_CALLBACK(cmd, params) \
    do { \
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withUISession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, nullptr); \
    } while(0)

// ==================== System Session Macros ====================
// For commands initiated by timers, startup, background tasks

/**
 * @brief Helper macro for executing system commands (timers, startup, background)
 * 
 * Usage:
 *   RUN_SYSTEM_COMMAND("CommandName", params, callbackMethod);
 */
#define RUN_SYSTEM_COMMAND(cmd, params, callback) \
    do { \
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSystemSession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, \
            [self](const QVariant& result) { \
                if (self) self->callback(result); \
            }); \
    } while(0)

/**
 * @brief Helper macro for system commands with lambda callback
 * Note: Uses variadic args to support lambdas with comma-separated captures
 */
#define RUN_SYSTEM_COMMAND_LAMBDA(cmd, params, ...) \
    do { \
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSystemSession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, __VA_ARGS__); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget system commands (no callback)
 */
#define RUN_SYSTEM_COMMAND_NO_CALLBACK(cmd, params) \
    do { \
        auto [ctx, session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSystemSession() \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, session, nullptr); \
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
 * @param sess IExecutionSession* - the session to use
 * @param callback Member function name to call with result
 */
#define RUN_COMMAND_WITH_SESSION(cmd, params, sess, callback) \
    do { \
        auto [ctx, _session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSession(sess) \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        QPointer<std::remove_pointer_t<decltype(this)>> self = this; \
        DapTaskRunner::runWithContext(cmd, params, ctx, _session, \
            [self](const QVariant& result) { \
                if (self) self->callback(result); \
            }); \
    } while(0)

/**
 * @brief Helper macro for executing commands with explicit session and lambda callback
 */
#define RUN_COMMAND_WITH_SESSION_LAMBDA(cmd, params, sess, ...) \
    do { \
        auto [ctx, _session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSession(sess) \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, _session, __VA_ARGS__); \
    } while(0)

/**
 * @brief Helper macro for fire-and-forget commands with explicit session
 */
#define RUN_COMMAND_WITH_SESSION_NO_CALLBACK(cmd, params, sess) \
    do { \
        auto [ctx, _session] = CommandExecution::OperationContextBuilder::create(cmd) \
            .withSession(sess) \
            .withParams(params) \
            .withNodeUrl(DapNodeMode::getNodeUrl()) \
            .withNodeMode(DapNodeMode::getNodeModeString()) \
            .build(); \
        DapTaskRunner::runWithContext(cmd, params, ctx, _session, nullptr); \
    } while(0)

#endif // DAP_COMMAND_INVOCATION_HELPER_H

