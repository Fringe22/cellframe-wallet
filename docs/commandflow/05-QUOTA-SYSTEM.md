# Система квот (Quota System)

## Назначение

Система квот определяет **нужно ли подтверждение пользователя** для выполнения операции. Это ключевой механизм для:
- Auto-approve read операций
- "Don't ask again" для доверенных методов
- Ограничений для Web3 dApps
- Rate limiting (в будущем)

---

## QuotaDecision — Результат проверки

```cpp
enum class QuotaDecision {
    Denied,           // Операция запрещена (высший приоритет)
    ApprovalRequired, // Разрешена, но требует подтверждения
    AutoApproved      // Разрешена без подтверждения (низший приоритет)
};
```

### Приоритет при комбинировании

```
Denied > ApprovalRequired > AutoApproved
```

**Логика**:
- Если **ЛЮБАЯ** квота возвращает `Denied` → операция отклонена
- Если **ЛЮБАЯ** квота возвращает `ApprovalRequired` → нужно подтверждение
- Только если **ВСЕ** квоты возвращают `AutoApproved` → auto-approve

---

## QuotaCheckResult — Структура результата

```cpp
struct QuotaCheckResult {
    QuotaDecision decision = QuotaDecision::ApprovalRequired;
    QString message;
    
    // Factory methods
    static QuotaCheckResult deny(const QString& reason);
    static QuotaCheckResult requireApproval(const QString& msg = QString());
    static QuotaCheckResult autoApprove(const QString& msg = QString());
    
    // Combine two results - stricter wins
    static QuotaCheckResult combine(const QuotaCheckResult& a, const QuotaCheckResult& b);
    
    // Helpers
    bool isAllowed() const { return decision != QuotaDecision::Denied; }
    bool canSkipApproval() const { return decision == QuotaDecision::AutoApproved; }
};
```

---

## ISessionQuota — Интерфейс квоты

```cpp
class ISessionQuota {
public:
    virtual ~ISessionQuota() = default;
    
    // Identity
    virtual QString quotaType() const = 0;          // Уникальный тип ("ReadOnlyAutoApprove")
    virtual QString description() const;            // Для UI
    
    // Core check
    virtual QuotaCheckResult check(
        const ICommandDescriptor* descriptor,
        const QVariantMap& params) const = 0;
    
    // Execution tracking
    virtual void recordExecution(descriptor, params) {}
    virtual void reset() {}
    
    // Persistence
    virtual QJsonObject toJson() const { return {{"type", quotaType()}}; }
    virtual QJsonObject usageInfo() const { return {}; }
};
```

---

## Встроенные квоты

### 1. ReadOnlyAutoApproveQuota

**Назначение**: Auto-approve всех read операций.

```cpp
class ReadOnlyAutoApproveQuota : public ISessionQuota {
public:
    QString quotaType() const override { return "ReadOnlyAutoApprove"; }
    QString description() const override { return "Auto-approve read-only operations"; }
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                          const QVariantMap& params) const override {
        Q_UNUSED(params)
        if (descriptor && descriptor->type() == CommandType::Read) {
            return QuotaCheckResult::autoApprove("Read operation auto-approved");
        }
        // Write ops - doesn't change default (ApprovalRequired)
        return QuotaCheckResult::requireApproval();
    }
};
```

**Где используется**:
- `UISession` — добавляется по умолчанию
- Web3 сессии — может добавляться при подключении

### 2. TrustedMethodsQuota

**Назначение**: Auto-approve конкретных методов ("don't ask again").

```cpp
class TrustedMethodsQuota : public ISessionQuota {
public:
    explicit TrustedMethodsQuota(const QStringList& trustedMethods = {})
        : m_trustedMethods(trustedMethods) {}
    
    QString quotaType() const override { return "TrustedMethods"; }
    QString description() const override { return "Auto-approve trusted methods"; }
    
    void addTrustedMethod(const QString& method) { m_trustedMethods.append(method); }
    void removeTrustedMethod(const QString& method) { m_trustedMethods.removeAll(method); }
    QStringList trustedMethods() const { return m_trustedMethods; }
    
    QuotaCheckResult check(const ICommandDescriptor* descriptor,
                          const QVariantMap& params) const override {
        Q_UNUSED(params)
        if (!descriptor) {
            return QuotaCheckResult::requireApproval();
        }
        
        if (m_trustedMethods.contains(descriptor->commandName())) {
            return QuotaCheckResult::autoApprove("Trusted method auto-approved");
        }
        // Check aliases too
        for (const QString& alias : descriptor->aliases()) {
            if (m_trustedMethods.contains(alias)) {
                return QuotaCheckResult::autoApprove("Trusted method (alias) auto-approved");
            }
        }
        // Not in trusted list - doesn't change default
        return QuotaCheckResult::requireApproval();
    }
    
    QJsonObject toJson() const override {
        return {
            {"type", quotaType()},
            {"methods", QJsonArray::fromStringList(m_trustedMethods)}
        };
    }
    
private:
    QStringList m_trustedMethods;
};
```

**Применение**:
- UI "Don't ask again" checkbox → `session->addQuota(TrustedMethodsQuota([method]))`
- Персистится в сессии для восстановления

---

## Проверка квот в сессии

### ExecutionSessionBase::checkQuotas()

```cpp
QuotaCheckResult ExecutionSessionBase::checkQuotas(
    const ICommandDescriptor* descriptor,
    const QVariantMap& params) const 
{
    if (!descriptor) {
        return QuotaCheckResult::requireApproval("Unknown command");
    }
    
    // === STEP 1: Start with descriptor's default ===
    QuotaCheckResult result;
    ApprovalRequirement requirement = descriptor->approvalRequirement();
    
    switch (requirement) {
        case ApprovalRequirement::None:
            result = QuotaCheckResult::autoApprove("No approval required by descriptor");
            break;
            
        case ApprovalRequirement::Required:
            // CANNOT be overridden - return immediately
            return QuotaCheckResult::requireApproval("Always requires approval");
            
        case ApprovalRequirement::Optional:
        default:
            result = QuotaCheckResult::requireApproval("Default: approval required");
            break;
    }
    
    // === STEP 2: Apply all quotas - stricter wins ===
    for (const auto& quota : m_quotas) {
        QuotaCheckResult quotaResult = quota->check(descriptor, params);
        result = QuotaCheckResult::combine(result, quotaResult);
        
        // Early exit if denied
        if (result.decision == QuotaDecision::Denied) {
            return result;
        }
    }
    
    return result;
}
```

### SystemSession — Всё auto-approve

```cpp
QuotaCheckResult SystemSession::checkQuotas(
    const ICommandDescriptor* descriptor,
    const QVariantMap& params) const 
{
    Q_UNUSED(descriptor)
    Q_UNUSED(params)
    // System operations always auto-approved
    return QuotaCheckResult::autoApprove("System session: auto-approved");
}
```

---

## ApprovalRequirement — Требования команды

Каждая команда через `ICommandDescriptor` определяет свои требования:

```cpp
enum class ApprovalRequirement {
    None,       // Не требует подтверждения (Read команды)
    Optional,   // Может быть переопределено квотами (Write по умолчанию)
    Required    // ВСЕГДА требует подтверждения (нельзя переопределить)
};
```

### Взаимодействие с квотами

```
┌──────────────────────┬────────────────────────────────────────────────────┐
│ ApprovalRequirement  │ Влияние квот                                        │
├──────────────────────┼────────────────────────────────────────────────────┤
│ None                 │ Начинаем с AutoApproved, квоты могут ужесточить     │
│ Optional             │ Начинаем с ApprovalRequired, квоты могут ослабить   │
│ Required             │ ИГНОРИРОВАТЬ квоты — всегда ApprovalRequired        │
└──────────────────────┴────────────────────────────────────────────────────┘
```

**Пример**:
- `DapGetWalletInfoCommand` → `ApprovalRequirement::None` → Read → AutoApproved
- `DapTxCreate` → `ApprovalRequirement::Optional` → Write → зависит от квот
- `DapTxStakeLock` с `Required` → всегда показывать popup

---

## QuotaFactory — Фабрика квот

### Регистрация типов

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

### Встроенные типы

```cpp
void QuotaFactory::registerBuiltinTypes() {
    // ReadOnlyAutoApproveQuota
    registerQuotaType("ReadOnlyAutoApprove", [](const QJsonObject&) {
        return std::make_shared<ReadOnlyAutoApproveQuota>();
    });
    
    // TrustedMethodsQuota
    registerQuotaType("TrustedMethods", [](const QJsonObject& json) {
        QStringList methods;
        QJsonArray methodsArray = json["methods"].toArray();
        for (const QJsonValue& v : methodsArray) {
            methods.append(v.toString());
        }
        return std::make_shared<TrustedMethodsQuota>(methods);
    });
}
```

### Расширение — добавление своих квот

```cpp
// В коде инициализации:
QuotaFactory::instance()->registerQuotaType("AmountLimit", 
    [](const QJsonObject& json) {
        double maxAmount = json["maxAmount"].toDouble();
        QString ticker = json["ticker"].toString();
        return std::make_shared<AmountLimitQuota>(maxAmount, ticker);
    });
```

---

## Персистентность квот

### Сохранение в сессии

```cpp
QJsonObject ExecutionSessionBase::toJson() const {
    QJsonObject json;
    // ... other fields ...
    
    // Serialize quotas
    QJsonArray quotasArray;
    for (const auto& quota : m_quotas) {
        quotasArray.append(quota->toJson());
    }
    if (!quotasArray.isEmpty()) {
        json["quotas"] = quotasArray;
    }
    
    return json;
}
```

### Восстановление

```cpp
bool ExecutionSessionBase::restoreFromJson(const QJsonObject& json) {
    // ... restore other fields ...
    
    // Restore quotas using factory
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

### Пример JSON

```json
{
  "sessionId": "web3-session-123",
  "quotas": [
    {"type": "ReadOnlyAutoApprove"},
    {"type": "TrustedMethods", "methods": ["cellframe_getBalance", "cellframe_getNetworks"]}
  ]
}
```

---

## Управление квотами сессии

```cpp
class ExecutionSessionBase {
public:
    QList<std::shared_ptr<ISessionQuota>> quotas() const { return m_quotas; }
    
    void addQuota(std::shared_ptr<ISessionQuota> quota) {
        if (quota) {
            // Remove existing quota of same type (replace)
            removeQuota(quota->quotaType());
            m_quotas.append(quota);
        }
    }
    
    void removeQuota(const QString& quotaType) {
        for (int i = m_quotas.size() - 1; i >= 0; --i) {
            if (m_quotas[i]->quotaType() == quotaType) {
                m_quotas.removeAt(i);
            }
        }
    }
    
    void clearQuotas() { m_quotas.clear(); }
};
```

---

## Отслеживание выполнения

```cpp
void ExecutionSessionBase::recordExecution(
    const ICommandDescriptor* descriptor,
    const QVariantMap& params) 
{
    // Propagate to all quotas
    for (auto& quota : m_quotas) {
        quota->recordExecution(descriptor, params);
    }
}
```

Используется в `AppCommandDispatcher::processRequest()`:
```cpp
// После успешной отправки на выполнение
if (request.session && descriptor) {
    request.session->recordExecution(descriptor, request.params);
}
```

---

## Проверка в Web3Dispatcher

```cpp
QuotaCheckResult Web3Dispatcher::checkMethodPermission(
    const QString& method,
    IWeb3Session* session,
    const QJsonObject& params) const 
{
    Web3Method* methodImpl = Web3MethodRegistry::instance()->findMethod(method);
    if (!methodImpl) {
        return QuotaCheckResult::deny("Unknown method");
    }
    
    // Get or create execution session adapter
    Web3ExecutionSession* execSession = getExecutionSession(session);
    
    // Delegate to session's quota check
    auto* descriptor = CommandRegistry::instance()->findCommand(methodImpl->commandClass());
    return execSession->checkQuotas(descriptor, params.toVariantMap());
}
```

---

## Диаграмма проверки квот

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  AppCommandDispatcher::processRequest()                                      │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  QuotaCheckResult = session.checkQuotas(descriptor, params)                  │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │  1. Check ApprovalRequirement:                                          │ │
│  │     • None → start with AutoApproved                                    │ │
│  │     • Required → RETURN ApprovalRequired immediately                    │ │
│  │     • Optional → start with ApprovalRequired                            │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
│                                   │                                          │
│                                   ▼                                          │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │  2. For each quota in session.quotas():                                 │ │
│  │     quotaResult = quota.check(descriptor, params)                       │ │
│  │     result = QuotaCheckResult::combine(result, quotaResult)             │ │
│  │     IF result == Denied → RETURN immediately                            │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
│                                   │                                          │
│                                   ▼                                          │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │  3. Return combined result                                              │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  Route based on result.decision:                                             │
│  • Denied → handleError()                                                    │
│  • ApprovalRequired → DapOperationUIManager (show popup)                     │
│  • AutoApproved → execute directly                                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Сигналы

```cpp
class ExecutionSessionBase : public QObject {
signals:
    void quotaExceeded(const QString& quotaType, const QString& message);
};
```

Используется для уведомления UI о превышении лимитов (rate limiting, amount limits).

