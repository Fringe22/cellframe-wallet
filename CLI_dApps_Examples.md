# 🔧 Простые dApps с интеграцией CLI команд Cellframe Node

## Обзор

Эти dApps демонстрируют интеграцию с CLI командами `cellframe-node-cli.exe` для работы с блокчейном Cellframe. Они просты в реализации, но показывают реальное взаимодействие с сетью.

## 🎯 Критерии CLI dApps

- **Время разработки:** 3-6 часов
- **Сложность:** Простая-средняя
- **Зависимости:** QML + CLI интеграция
- **Функциональность:** Одна основная CLI команда
- **Безопасность:** Только чтение данных (без транзакций)

---

## 📱 Простые CLI dApps

### 1. 📊 Node Status Viewer

**Описание:** Просмотр статуса и статистики ноды

**CLI команды:**
- `cellframe-node-cli.exe stats` - статистика ноды
- `cellframe-node-cli.exe version` - версия ПО
- `cellframe-node-cli.exe node` - информация о ноде

**Функции:**
- Отображение статистики ноды
- Показ версии ПО
- Мониторинг состояния сети
- Автообновление данных каждые 30 секунд

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 3-4 часа

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe stats
# Выводит статистику сети, блоков, транзакций

cellframe-node-cli.exe version
# Выводит версию cellframe-node
```

---

### 2. 🔍 Transaction Explorer

**Описание:** Просмотр истории транзакций

**CLI команды:**
- `cellframe-node-cli.exe tx_history` - история транзакций
- `cellframe-node-cli.exe tx_verify` - верификация транзакций

**Функции:**
- Просмотр истории транзакций по адресу
- Поиск транзакций по хешу
- Верификация статуса транзакций
- Фильтрация по типу транзакций

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 4-5 часов

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe tx_history <address>
# Выводит историю транзакций для адреса

cellframe-node-cli.exe tx_verify <tx_hash>
# Проверяет статус транзакции
```

---

### 3. 🪙 Token Information Viewer

**Описание:** Просмотр информации о токенах

**CLI команды:**
- `cellframe-node-cli.exe token` - информация о токенах
- `cellframe-node-cli.exe token_decl` - декларации токенов

**Функции:**
- Просмотр списка токенов
- Детальная информация о токене
- Поиск токенов по символу
- Отображение метаданных токенов

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 3-4 часа

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe token
# Выводит список всех токенов

cellframe-node-cli.exe token <token_id>
# Выводит информацию о конкретном токене
```

---

### 4. 📋 Ledger Explorer

**Описание:** Просмотр информации о леджере

**CLI команды:**
- `cellframe-node-cli.exe ledger` - информация о леджере
- `cellframe-node-cli.exe block` - информация о блоках

**Функции:**
- Просмотр текущего состояния леджера
- Информация о последних блоках
- Статистика блокчейна
- Поиск блоков по номеру

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 3-4 часа

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe ledger
# Выводит информацию о леджере

cellframe-node-cli.exe block <block_number>
# Выводит информацию о блоке
```

---

### 5. 🌐 Network Status Monitor

**Описание:** Мониторинг состояния сети

**CLI команды:**
- `cellframe-node-cli.exe net` - команды сети
- `cellframe-node-cli.exe net_srv` - сетевые сервисы

**Функции:**
- Мониторинг состояния сети
- Просмотр активных соединений
- Статистика сетевой активности
- Уведомления о проблемах сети

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 4-5 часов

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe net
# Выводит информацию о сети

cellframe-node-cli.exe net_srv
# Выводит информацию о сетевых сервисах
```

---

### 6. 🔍 Global Database Explorer

**Описание:** Просмотр глобальной базы данных

**CLI команды:**
- `cellframe-node-cli.exe global_db` - работа с глобальной БД
- `cellframe-node-cli.exe gdb_export` - экспорт БД
- `cellframe-node-cli.exe gdb_import` - импорт БД

**Функции:**
- Просмотр содержимого глобальной БД
- Поиск записей в БД
- Экспорт данных в JSON
- Статистика БД

**Сложность:** ⭐⭐⭐ (Средне)
**Время разработки:** 5-6 часов

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe global_db
# Выводит информацию о глобальной БД

cellframe-node-cli.exe gdb_export
# Экспортирует БД в JSON
```

---

### 7. 📊 Mempool Monitor

**Описание:** Мониторинг мемпула транзакций

**CLI команды:**
- `cellframe-node-cli.exe mempool` - работа с мемпулом
- `cellframe-node-cli.exe tx_verify` - верификация транзакций

**Функции:**
- Просмотр транзакций в мемпуле
- Статистика мемпула
- Мониторинг размера мемпула
- Уведомления о новых транзакциях

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 3-4 часа

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe mempool
# Выводит информацию о мемпуле

cellframe-node-cli.exe tx_verify <tx_hash>
# Проверяет транзакцию в мемпуле
```

---

### 8. 🗳️ Poll/Voting Viewer

**Описание:** Просмотр голосований и опросов

**CLI команды:**
- `cellframe-node-cli.exe poll` - команды голосования
- `cellframe-node-cli.exe decree` - работа с декретами

**Функции:**
- Просмотр активных голосований
- Результаты опросов
- История голосований
- Информация о декретах

**Сложность:** ⭐⭐ (Просто)
**Время разработки:** 4-5 часов

**Пример вывода CLI:**
```bash
cellframe-node-cli.exe poll
# Выводит информацию о голосованиях

cellframe-node-cli.exe decree
# Выводит информацию о декретах
```

---

## 🛠️ Техническая реализация

### Интеграция с CLI

```qml
import QtQuick 2.4
import QtQuick.Controls 2.5
import QtQuick.Layouts 1.3

Page {
    id: cliApp
    
    property string cliPath: "C:/Program Files/cellframe-node/cellframe-node-cli.exe"
    property var cliData: null
    
    // Компонент для выполнения CLI команд
    Connections {
        target: cliExecutor
        
        function onCommandCompleted(command, output, error) {
            if (error) {
                console.error("CLI Error:", error)
            } else {
                cliData = parseCliOutput(output)
                updateUI()
            }
        }
    }
    
    // Выполнение CLI команды
    function executeCliCommand(command) {
        cliExecutor.executeCommand(cliPath + " " + command)
    }
    
    // Парсинг вывода CLI
    function parseCliOutput(output) {
        // Парсинг вывода в зависимости от команды
        return output
    }
    
    // Обновление UI
    function updateUI() {
        // Обновление интерфейса с данными CLI
    }
}
```

### C++ Backend для CLI

```cpp
// CLIExecutor.h
class CLIExecutor : public QObject
{
    Q_OBJECT
    
public:
    explicit CLIExecutor(QObject *parent = nullptr);
    
public slots:
    void executeCommand(const QString &command);
    
signals:
    void commandCompleted(const QString &command, const QString &output, const QString &error);
    
private:
    QProcess *m_process;
};

// CLIExecutor.cpp
void CLIExecutor::executeCommand(const QString &command)
{
    if (m_process) {
        m_process->kill();
        m_process->deleteLater();
    }
    
    m_process = new QProcess(this);
    
    connect(m_process, &QProcess::finished, [this](int exitCode) {
        QString output = QString::fromUtf8(m_process->readAllStandardOutput());
        QString error = QString::fromUtf8(m_process->readAllStandardError());
        
        emit commandCompleted(m_process->program(), output, error);
    });
    
    m_process->start(command);
}
```

---

## 📋 Чек-лист тестирования CLI dApps

- [ ] CLI команды выполняются корректно
- [ ] Вывод CLI парсится правильно
- [ ] UI обновляется с данными CLI
- [ ] Обработка ошибок CLI
- [ ] Автообновление данных работает
- [ ] Нет блокировки UI при выполнении CLI
- [ ] Безопасность выполнения команд
- [ ] Логирование CLI операций

---

## 🔒 Безопасность

### Рекомендации:

1. **Только чтение** - использовать только команды для чтения данных
2. **Валидация команд** - проверять команды перед выполнением
3. **Таймауты** - устанавливать таймауты для CLI команд
4. **Логирование** - логировать все CLI операции
5. **Обработка ошибок** - корректно обрабатывать ошибки CLI

### Запрещенные команды:
- `tx_create` - создание транзакций
- `wallet` - операции с кошельком
- `token_emit` - эмиссия токенов
- `remove` - удаление данных
- `exit` - выход из приложения

---

## 🚀 Рекомендуемый порядок разработки

### Первая волна (базовое тестирование):
1. **Node Status Viewer** - проверка базовой CLI интеграции
2. **Token Information Viewer** - работа с данными токенов
3. **Ledger Explorer** - просмотр блокчейн данных

### Вторая волна (расширенное тестирование):
4. **Transaction Explorer** - работа с транзакциями
5. **Network Status Monitor** - мониторинг сети
6. **Mempool Monitor** - мониторинг мемпула

### Третья волна (полное тестирование):
7. **Global Database Explorer** - работа с БД
8. **Poll/Voting Viewer** - просмотр голосований

Эти CLI dApps демонстрируют реальную интеграцию с блокчейном Cellframe и могут служить основой для более сложных приложений! 