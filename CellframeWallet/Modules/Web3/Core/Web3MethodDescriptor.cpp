/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#include "Web3MethodDescriptor.h"
#include "handlers/Core/CommandRegistry.h"

#include <QDebug>

#define LOG_TAG "[Web3MethodDescriptor]"

namespace Web3 {

using namespace CommandExecution;

Web3MethodDescriptor::Web3MethodDescriptor(const Web3Method* method)
    : m_method(method)
{
}

QString Web3MethodDescriptor::commandName() const {
    return m_method ? m_method->methodName() : QString();
}

QStringList Web3MethodDescriptor::aliases() const {
    return m_method ? m_method->methodAliases() : QStringList();
}

CommandType Web3MethodDescriptor::type() const {
    if (!m_method) {
        return CommandType::Read;
    }
    
    // Methods that require approval are typically write operations
    return m_method->requiresApproval() ? CommandType::Write : CommandType::Read;
}

ApprovalRequirement Web3MethodDescriptor::approvalRequirement() const {
    if (!m_method) {
        return ApprovalRequirement::Required;
    }
    
    if (m_method->requiresApproval()) {
        // Web3 methods that require approval should be Optional
        // (can be auto-approved by quotas)
        return ApprovalRequirement::Optional;
    }
    
    return ApprovalRequirement::None;
}

QString Web3MethodDescriptor::category() const {
    return m_method ? m_method->category() : "general";
}

QString Web3MethodDescriptor::description() const {
    return m_method ? m_method->description() : QString();
}

bool Web3MethodDescriptor::usesTransactionQueue() const {
    if (!m_method) {
        return false;
    }
    
    // Transaction-related categories use queue
    QString cat = m_method->category();
    return cat == "transaction" || cat == "stake" || cat == "exchange" || 
           cat == "voting" || cat == "shared";
}

bool Web3MethodDescriptor::requiresEnrichment() const {
    // Write methods need enrichment
    return type() == CommandType::Write;
}

QString Web3MethodDescriptor::workerClassName() const {
    return m_method ? m_method->commandClass() : QString();
}

void registerWeb3Methods() {
    auto* commandRegistry = CommandRegistry::instance();
    auto* methodRegistry = Web3MethodRegistry::instance();
    
    qInfo() << LOG_TAG << "Registering Web3 methods...";
    
    for (Web3Method* method : methodRegistry->getAllMethods()) {
        if (!method) continue;
        
        // Check if already registered (by command class)
        QString cmdClass = method->commandClass();
        if (commandRegistry->isRegistered(cmdClass)) {
            // Already registered as a regular command
            // Just add the Web3 method name as an alias
            qDebug() << LOG_TAG << "Command" << cmdClass << "already registered,"
                    << "adding alias:" << method->methodName();
            // Note: would need to extend CommandRegistry to support adding aliases
            // to existing commands. For now, skip.
            continue;
        }
        
        // Check if method name already registered
        if (commandRegistry->isRegistered(method->methodName())) {
            qDebug() << LOG_TAG << "Method" << method->methodName() << "already registered";
            continue;
        }
        
        // Create and register descriptor
        commandRegistry->registerCommand(
            std::make_unique<Web3MethodDescriptor>(method));
        
        qDebug() << LOG_TAG << "Registered:" << method->methodName()
                << "→" << cmdClass
                << "approval:" << method->requiresApproval();
    }
    
    qInfo() << LOG_TAG << "Registered" << methodRegistry->getMethodNames().size() << "Web3 methods";
}

} // namespace Web3

