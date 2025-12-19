/*
 * Authors:
 * Copyright (c) DeM Labs Inc.
 * License: GNU General Public License
 */

#ifndef WEB3_METHOD_DESCRIPTOR_H
#define WEB3_METHOD_DESCRIPTOR_H

#include "handlers/Core/ICommandDescriptor.h"
#include "../Methods/Web3Method.h"

namespace Web3 {

/**
 * @brief Adapter that exposes Web3Method as ICommandDescriptor
 * 
 * This allows Web3 methods to be registered in CommandRegistry
 * and used with the unified command dispatcher.
 * 
 * The descriptor extracts metadata from Web3Method:
 * - methodName() → commandName()
 * - methodAliases() → aliases()
 * - requiresApproval() → approvalRequirement()
 * - category() → category()
 * - commandClass() → workerClassName()
 */
class Web3MethodDescriptor : public CommandExecution::ICommandDescriptor {
public:
    explicit Web3MethodDescriptor(const Web3Method* method);
    
    QString commandName() const override;
    QStringList aliases() const override;
    CommandExecution::CommandType type() const override;
    CommandExecution::ApprovalRequirement approvalRequirement() const override;
    QString category() const override;
    QString description() const override;
    bool usesTransactionQueue() const override;
    bool requiresEnrichment() const override;
    QString workerClassName() const override;
    
    /**
     * @brief Get underlying Web3Method
     */
    const Web3Method* method() const { return m_method; }
    
private:
    const Web3Method* m_method;
};

/**
 * @brief Register all Web3 methods in CommandRegistry
 * 
 * Iterates through Web3MethodRegistry and creates
 * CommandDescriptors for each method.
 */
void registerWeb3Methods();

} // namespace Web3

#endif // WEB3_METHOD_DESCRIPTOR_H

