# Принципы проектирования: SOLID, KISS, DRY

> [!note] Навигация
> ← [[04-Inheritance|Наследование]] | [[README|Оглавление]] | **SOLID, KISS, DRY** | [[06-Containers|Контейнеры]] →

---

Это теоретические принципы, которые помогают писать **поддерживаемый**, **расширяемый** и **понятный** код. Они не про синтаксис, а про **мышление** при проектировании.

Зачем они вообще нужны? Код живёт дольше, чем кажется. Проект, который ты пишешь сейчас, через полгода будут дорабатывать ты же (забыв половину контекста) или коллеги. Хорошая архитектура — это когда добавление новой фичи или исправление бага не превращается в переписывание половины кодовой базы.

Эти принципы — не догмы. Иногда их стоит нарушить ради простоты или производительности. Но знать их нужно, чтобы **осознанно** выбирать, когда следовать, а когда отступить.

---

## SOLID

SOLID — это пять принципов объектно-ориентированного проектирования, сформулированных Робертом Мартином (Uncle Bob). Каждая буква — отдельный принцип. Вместе они формируют подход к созданию гибкой архитектуры.

---

### S — Single Responsibility Principle (Принцип единственной ответственности)

> **Каждый класс должен отвечать за одну вещь.**

Если класс делает слишком много — его сложно понять, тестировать и изменять.

**Плохо:**

```cpp
class UserManager
{
public:
    void createUser(const QString &name);
    void deleteUser(int id);
    void sendEmail(const QString &to, const QString &body);  // Не его дело
    void generateReport();                                     // Тоже не его дело
    void saveToDatabase();                                     // И это тоже
};
```

**Хорошо:**

```cpp
class UserService
{
public:
    void createUser(const QString &name);
    void deleteUser(int id);
};

class EmailService
{
public:
    void sendEmail(const QString &to, const QString &body);
};

class ReportGenerator
{
public:
    void generateReport(const QList<User> &users);
};
```

Каждый класс — одна ответственность. Изменение логики отправки email не затрагивает UserService. Более того, каждый класс можно тестировать независимо, а при ошибке в отправке email ты точно знаешь, в каком классе искать проблему.

Как понять, что класс нарушает SRP? Если при описании его задачи ты используешь слово «и» — вероятно, в нём две ответственности: «создаёт пользователей **и** отправляет email».

---

### O — Open/Closed Principle (Принцип открытости/закрытости)

> **Класс должен быть открыт для расширения, но закрыт для модификации.**

Новое поведение добавляется через наследование или композицию, а не через правку существующего кода.

**Плохо:**

```cpp
class PaymentProcessor
{
public:
    void process(const QString &type, double amount)
    {
        if(type == "card")
        {
            // логика оплаты картой
        }
        else if(type == "crypto")
        {
            // логика оплаты криптой
        }
        // Каждый новый способ → правка этого класса
    }
};
```

**Хорошо:**

```cpp
class PaymentMethod
{
public:
    virtual ~PaymentMethod() = default;
    virtual void pay(double amount) = 0;
};

class CardPayment : public PaymentMethod
{
public:
    void pay(double amount) override { /* оплата картой */ }
};

class CryptoPayment : public PaymentMethod
{
public:
    void pay(double amount) override { /* оплата криптой */ }
};

// Новый способ? Просто создай новый класс — PaymentProcessor не меняется:
class PaymentProcessor
{
public:
    void process(PaymentMethod *method, double amount)
    {
        method->pay(amount);
    }
};
```

---

### L — Liskov Substitution Principle (Принцип подстановки Лисков)

> **Объект наследника должен работать везде, где ожидается объект базового класса, не ломая логику.**

**Плохо:**

```cpp
class Bird
{
public:
    virtual void fly() { qDebug() << "Flying!"; }
};

class Penguin : public Bird
{
public:
    void fly() override
    {
        throw std::runtime_error("Penguins can't fly!");
        // Нарушение: код, ожидающий Bird, упадёт на Penguin
    }
};
```

**Хорошо:**

```cpp
class Bird
{
public:
    virtual ~Bird() = default;
    virtual void move() = 0;
};

class FlyingBird : public Bird
{
public:
    void move() override { qDebug() << "Flying!"; }
};

class Penguin : public Bird
{
public:
    void move() override { qDebug() << "Swimming!"; }
};

// Теперь любой Bird может move() — никаких сюрпризов
```

---

### I — Interface Segregation Principle (Принцип разделения интерфейсов)

> **Не заставляй клиента зависеть от методов, которые он не использует.**

**Плохо:**

```cpp
class IWorker
{
public:
    virtual void work() = 0;
    virtual void eat() = 0;
    virtual void sleep() = 0;
};

class Robot : public IWorker
{
public:
    void work() override { /* работает */ }
    void eat() override  { /* ???  робот не ест */ }
    void sleep() override { /* ??? робот не спит */ }
};
```

**Хорошо:**

```cpp
class IWorkable
{
public:
    virtual ~IWorkable() = default;
    virtual void work() = 0;
};

class IFeedable
{
public:
    virtual ~IFeedable() = default;
    virtual void eat() = 0;
};

class Human : public IWorkable, public IFeedable
{
public:
    void work() override { /* работает */ }
    void eat() override  { /* ест */ }
};

class Robot : public IWorkable
{
public:
    void work() override { /* работает */ }
    // Не нужен eat() — Robot не реализует IFeedable
};
```

---

### D — Dependency Inversion Principle (Принцип инверсии зависимостей)

> **Зависи от абстракций, а не от конкретных реализаций.**

**Плохо:**

```cpp
class MySqlDatabase
{
public:
    void save(const QString &data) { /* сохраняет в MySQL */ }
};

class UserService
{
public:
    void saveUser(const QString &name)
    {
        m_db.save(name);  // Жёстко привязан к MySQL
    }

private:
    MySqlDatabase m_db;  // Конкретная реализация
};
```

**Хорошо:**

```cpp
class IDatabase
{
public:
    virtual ~IDatabase() = default;
    virtual void save(const QString &data) = 0;
};

class MySqlDatabase : public IDatabase
{
public:
    void save(const QString &data) override { /* MySQL */ }
};

class SqliteDatabase : public IDatabase
{
public:
    void save(const QString &data) override { /* SQLite */ }
};

class UserService
{
public:
    UserService(IDatabase *db) : m_db(db) {}  // Зависит от абстракции

    void saveUser(const QString &name)
    {
        m_db->save(name);  // Работает с любой БД
    }

private:
    IDatabase *m_db;  // Абстракция, не конкретный класс
};
```

Теперь можно заменить MySQL на SQLite (или на mock для тестов) без изменения UserService. Это особенно важно при тестировании: в unit-тестах подставляешь фейковую БД (mock), которая работает в памяти, а в продакшене — реальную. Код UserService при этом **один и тот же**.

---

## KISS — Keep It Simple, Stupid

> **Делай проще. Не усложняй без необходимости.**

**Плохо:**

```cpp
// «Универсальный» обработчик с фабрикой, стратегиями и 5 уровнями абстракции
// для задачи, которая решается одним if

class AbstractValidatorFactory
{
    virtual AbstractValidator* createValidator(ValidatorType type) = 0;
};
// ... 200 строк кода ...
```

**Хорошо:**

```cpp
bool isValidEmail(const QString &email)
{
    return email.contains("@") && email.contains(".");
}
```

> [!tip] Совет
> Не создавай абстракции «на будущее». Если сейчас нужна одна реализация — не делай интерфейс. Добавишь когда понадобится (это называется YAGNI — You Ain't Gonna Need It).

---

## DRY — Don't Repeat Yourself

> **Не повторяйся. Каждое знание должно иметь единственное представление в системе.**

**Плохо:**

```cpp
void processOrder()
{
    double price = quantity * unitPrice;
    double tax = price * 0.2;
    double total = price + tax;
    qDebug() << "Order total:" << total;
}

void processRefund()
{
    double price = quantity * unitPrice;   // Дублирование!
    double tax = price * 0.2;             // Дублирование!
    double total = price + tax;           // Дублирование!
    qDebug() << "Refund total:" << total;
}
```

**Хорошо:**

```cpp
double calculateTotal(int quantity, double unitPrice)
{
    double price = quantity * unitPrice;
    double tax = price * 0.2;
    return price + tax;
}

void processOrder(int quantity, double unitPrice)
{
    double total = calculateTotal(quantity, unitPrice);
    qDebug() << "Order total:" << total;
}

void processRefund(int quantity, double unitPrice)
{
    double total = calculateTotal(quantity, unitPrice);
    qDebug() << "Refund total:" << total;
}
```

Если ставка налога изменится — правишь **в одном месте**.

> [!warning] Внимание
> DRY — это не только про код. Это про **знание**. Если одна и та же бизнес-логика описана в двух местах — нарушение DRY. Если два похожих, но разных по смыслу куска кода выглядят одинаково — это **не** дублирование, и объединять их не надо.

---

## Итого — шпаргалка

| Принцип | Суть в одном предложении |
|---------|-------------------------|
| **S** — Single Responsibility | Один класс — одна задача |
| **O** — Open/Closed | Расширяй, не модифицируй |
| **L** — Liskov Substitution | Наследник не должен ломать контракт базы |
| **I** — Interface Segregation | Маленькие интерфейсы лучше больших |
| **D** — Dependency Inversion | Зависи от абстракций |
| **KISS** | Не усложняй |
| **DRY** | Не повторяйся |

---

> [!note] Навигация
> ← [[04-Inheritance|Наследование]] | [[README|Оглавление]] | **SOLID, KISS, DRY** | [[06-Containers|Контейнеры]] →
