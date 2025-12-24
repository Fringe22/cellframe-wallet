# Session Quotas

## Overview

Quotas control what operations a session can perform. They can:
- **Deny** operations entirely
- **Allow** operations to skip user approval (auto-approve)
- **Track** usage and enforce limits

## ISessionQuota Interface

```cpp
class ISessionQuota {
public:
    virtual ~ISessionQuota() = default;
    
    // Identification
    virtual QString quotaType() const = 0;
    virtual QString description() const;
    
    // Permission checking
    virtual QuotaCheckResult check(const ICommandDescriptor* descriptor,
                                   const QVariantMap& params) const = 0;
    
    // Usage tracking
    virtual void recordExecution(const ICommandDescriptor* descriptor,
                                 const QVariantMap& params);
    
    // Reset
    virtual void reset();
    
    // UI information
    virtual QJsonObject usageInfo() const;
    
    // Serialization
    virtual QJsonObject toJson() const;
};
```

## QuotaCheckResult

```cpp
struct QuotaCheckResult {
    bool allowed = true;        // Whether operation is allowed
    bool skipApproval = false;  // Whether approval can be skipped (auto-approve)
    QString message;            // Human-readable message
    
    static QuotaCheckResult allow(bool autoApprove = false, const QString& msg = QString());
    static QuotaCheckResult deny(const QString& reason);
};
```

## Quota Combination Rules

Multiple quotas can be combined:

1. **For execution to proceed**: ALL quotas must return `allowed=true`
2. **For auto-approve**: If ANY quota returns `skipApproval=true`, approval is skipped

```cpp
bool needsApproval(const ICommandDescriptor* descriptor, const QVariantMap& params) const {
    for (const auto& quota : quotas()) {
        QuotaCheckResult result = quota->check(descriptor, params);
        if (result.skipApproval) {
            return false;  // At least one quota allows auto-approve
        }
    }
    return true;  // Default to requiring approval
}
```

## Built-in Quota Types

### ReadOnlyAutoApproveQuota

Auto-approves all read operations:

```cpp
class ReadOnlyAutoApproveQuota : public ISessionQuota {
public:
    QString quotaType() const override { return "ReadOnlyAutoApprove"; }
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        if (descriptor->type() == CommandType::Read) {
            return QuotaCheckResult::allow(true, "Read operation auto-approved");
        }
        return QuotaCheckResult::allow(false);  // Write ops need normal flow
    }
};
```

**Usage**: Added to UISession by default.

### TrustedMethodsQuota

Auto-approves specific method names:

```cpp
class TrustedMethodsQuota : public ISessionQuota {
public:
    explicit TrustedMethodsQuota(const QStringList& trustedMethods = {});
    
    QString quotaType() const override { return "TrustedMethods"; }
    
    void addTrustedMethod(const QString& method);
    void removeTrustedMethod(const QString& method);
    QStringList trustedMethods() const;
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        if (m_trustedMethods.contains(descriptor->commandName())) {
            return QuotaCheckResult::allow(true, "Trusted method auto-approved");
        }
        // Also check aliases
        for (const QString& alias : descriptor->aliases()) {
            if (m_trustedMethods.contains(alias)) {
                return QuotaCheckResult::allow(true, "Trusted method (alias) auto-approved");
            }
        }
        return QuotaCheckResult::allow(false);
    }
    
    QJsonObject toJson() const override {
        return QJsonObject{
            {"type", quotaType()},
            {"methods", QJsonArray::fromStringList(m_trustedMethods)}
        };
    }
};
```

**Usage**: For Web3 sessions where specific methods are pre-approved during connection.

### AmountLimitQuota

Auto-approves transactions under a threshold:

```cpp
class AmountLimitQuota : public ISessionQuota {
public:
    explicit AmountLimitQuota(const QString& maxAmountDatoshi = "0",
                              const QString& token = QString());
    
    QString quotaType() const override { return "AmountLimit"; }
    
    void setMaxAmount(const QString& datoshi);
    void setToken(const QString& token);
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        // Only applies to write commands
        if (descriptor->type() != CommandType::Write) {
            return QuotaCheckResult::allow(false);
        }
        
        // Extract amount from params
        QString amount = params.value("amount").toString();
        if (amount.isEmpty()) {
            amount = params.value("value").toString();
        }
        
        // Token check if specified
        if (!m_token.isEmpty()) {
            QString txToken = params.value("token").toString();
            if (txToken != m_token) {
                return QuotaCheckResult::allow(false);  // Different token
            }
        }
        
        // Compare amounts
        qulonglong txAmount = amount.toULongLong();
        qulonglong maxAmount = m_maxAmount.toULongLong();
        
        if (txAmount <= maxAmount) {
            return QuotaCheckResult::allow(true,
                QString("Transaction under auto-approve limit"));
        }
        
        return QuotaCheckResult::allow(false);
    }
    
    QJsonObject toJson() const override {
        return QJsonObject{
            {"type", quotaType()},
            {"maxAmount", m_maxAmount},
            {"token", m_token}
        };
    }
};
```

**Usage**: For trusted dApps where small transactions can be auto-approved.

### TransactionLimitQuota

Limits total transactions per time period:

```cpp
class TransactionLimitQuota : public ISessionQuota {
public:
    explicit TransactionLimitQuota(int maxTransactions = 10, int periodHours = 24);
    
    QString quotaType() const override { return "TransactionLimit"; }
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        // Only count write commands
        if (descriptor->type() != CommandType::Write) {
            return QuotaCheckResult::allow(false);
        }
        
        // Check period reset
        checkPeriodReset();
        
        if (m_transactionCount >= m_maxTransactions) {
            return QuotaCheckResult::deny(
                QString("Transaction limit exceeded (%1/%2 in last %3 hours)")
                    .arg(m_transactionCount).arg(m_maxTransactions).arg(m_periodHours));
        }
        
        return QuotaCheckResult::allow(false);  // Allowed but needs approval
    }
    
    void recordExecution(const ICommandDescriptor* descriptor,
                         const QVariantMap& params) override {
        if (descriptor->type() == CommandType::Write) {
            checkPeriodReset();
            m_transactionCount++;
        }
    }
    
    void reset() override {
        m_transactionCount = 0;
        m_periodStart = QDateTime::currentDateTime();
    }
    
    QJsonObject usageInfo() const override {
        return QJsonObject{
            {"count", m_transactionCount},
            {"limit", m_maxTransactions},
            {"periodHours", m_periodHours},
            {"periodStart", m_periodStart.toString(Qt::ISODate)}
        };
    }
    
    QJsonObject toJson() const override {
        return QJsonObject{
            {"type", quotaType()},
            {"maxTransactions", m_maxTransactions},
            {"periodHours", m_periodHours},
            // Include runtime state for persistence
            {"currentCount", m_transactionCount},
            {"periodStart", m_periodStart.isValid() ? m_periodStart.toString(Qt::ISODate) : QString()}
        };
    }
    
    void restoreState(int count, const QDateTime& periodStart) {
        m_transactionCount = count;
        m_periodStart = periodStart;
        checkPeriodReset();  // Validate period hasn't expired
    }
    
private:
    void checkPeriodReset() {
        QDateTime now = QDateTime::currentDateTime();
        if (m_periodStart.isNull() || 
            m_periodStart.secsTo(now) > m_periodHours * 3600) {
            m_periodStart = now;
            m_transactionCount = 0;
        }
    }
    
    int m_maxTransactions;
    int m_periodHours;
    int m_transactionCount;
    QDateTime m_periodStart;
};
```

**Usage**: Rate limiting for Web3 sessions.

### CategoryRestrictionQuota

Denies commands from specified categories:

```cpp
class CategoryRestrictionQuota : public ISessionQuota {
public:
    explicit CategoryRestrictionQuota(const QStringList& deniedCategories = {});
    
    QString quotaType() const override { return "CategoryRestriction"; }
    
    void denyCategory(const QString& category);
    void allowCategory(const QString& category);
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        if (m_deniedCategories.contains(descriptor->category())) {
            return QuotaCheckResult::deny(
                QString("Category '%1' is not allowed").arg(descriptor->category()));
        }
        return QuotaCheckResult::allow(false);
    }
    
    QJsonObject toJson() const override {
        return QJsonObject{
            {"type", quotaType()},
            {"deniedCategories", QJsonArray::fromStringList(m_deniedCategories)}
        };
    }
};
```

**Usage**: Restricting Web3 session access to certain command categories.

## QuotaFactory

Factory for creating and deserializing quotas:

```cpp
class QuotaFactory {
public:
    using QuotaCreator = std::function<std::shared_ptr<ISessionQuota>(const QJsonObject&)>;
    
    static QuotaFactory* instance();
    
    void registerQuotaType(const QString& typeName, QuotaCreator creator);
    bool hasQuotaType(const QString& typeName) const;
    QStringList registeredTypes() const;
    
    std::shared_ptr<ISessionQuota> createFromJson(const QJsonObject& json) const;
    QList<std::shared_ptr<ISessionQuota>> createFromJsonArray(const QJsonArray& jsonArray) const;
};
```

### Registering Custom Quotas

```cpp
// In initialization code
QuotaFactory::instance()->registerQuotaType("MyCustomQuota",
    [](const QJsonObject& json) {
        QString param = json["param"].toString();
        return std::make_shared<MyCustomQuota>(param);
    });
```

### Built-in Types

Factory auto-registers:
- `ReadOnlyAutoApprove`
- `TrustedMethods`
- `AmountLimit`
- `TransactionLimit`
- `CategoryRestriction`

## Creating Custom Quotas

```cpp
class MyCustomQuota : public ISessionQuota {
public:
    MyCustomQuota(const QString& customParam)
        : m_customParam(customParam) {}
    
    QString quotaType() const override { return "MyCustomQuota"; }
    QString description() const override { return "My custom quota"; }
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                           const QVariantMap& params) const override {
        // Custom logic
        if (someCondition(descriptor, params)) {
            return QuotaCheckResult::allow(true, "Auto-approved by custom quota");
        }
        if (someOtherCondition()) {
            return QuotaCheckResult::deny("Denied by custom quota");
        }
        return QuotaCheckResult::allow(false);  // Allowed but needs approval
    }
    
    void recordExecution(const ICommandDescriptor* descriptor,
                         const QVariantMap& params) override {
        // Track usage
        m_executionCount++;
    }
    
    QJsonObject toJson() const override {
        return QJsonObject{
            {"type", quotaType()},
            {"customParam", m_customParam},
            {"executionCount", m_executionCount}  // Runtime state
        };
    }
    
    static std::shared_ptr<ISessionQuota> fromJson(const QJsonObject& json) {
        auto quota = std::make_shared<MyCustomQuota>(json["customParam"].toString());
        quota->m_executionCount = json["executionCount"].toInt();
        return quota;
    }
    
private:
    QString m_customParam;
    int m_executionCount = 0;
};

// Register
REGISTER_QUOTA_TYPE(MyCustomQuota)
```

## Quota Persistence

Quotas are serialized along with sessions:

```cpp
QJsonObject session.toJson() {
    QJsonObject json;
    // ... other session fields ...
    
    QJsonArray quotasArray;
    for (const auto& quota : m_quotas) {
        quotasArray.append(quota->toJson());
    }
    json["quotas"] = quotasArray;
    
    return json;
}
```

On restore:
```cpp
bool session.restoreFromJson(const QJsonObject& json) {
    // ... other fields ...
    
    if (json.contains("quotas")) {
        clearQuotas();
        QJsonArray quotasArray = json["quotas"].toArray();
        auto restoredQuotas = QuotaFactory::instance()->createFromJsonArray(quotasArray);
        for (auto& quota : restoredQuotas) {
            addQuota(quota);
        }
    }
    
    return true;
}
```

## Quota Usage Examples

### Limiting dApp Access

```cpp
// When approving Web3 connection
auto session = new Web3ExecutionSession(web3Session, this);

// Allow only specific networks
session->setAllowedNetworks({"Backbone"});

// Allow only wallet operations
session->setAllowedCategories({"wallet", "transaction"});

// Limit transactions
session->addQuota(std::make_shared<TransactionLimitQuota>(5, 24));

// Auto-approve reads
session->addQuota(std::make_shared<ReadOnlyAutoApproveQuota>());
```

### Premium dApp Access

```cpp
// Trusted dApp with more permissions
session->addQuota(std::make_shared<AmountLimitQuota>("1000000000000000000", "CELL")); // 1 CELL
session->addQuota(std::make_shared<TrustedMethodsQuota>({
    "cellframe_getWallets",
    "cellframe_getBalance",
    "cellframe_sendTransaction"  // Auto-approve for small amounts
}));
```

