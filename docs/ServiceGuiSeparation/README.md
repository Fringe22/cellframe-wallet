# Архитектура разделения Сервис-GUI

Документация по разделению Cellframe Wallet на два независимых процесса: **Сервис** (бэкенд-логика) и **GUI** (пользовательский интерфейс).

## Содержание

- [01-CURRENT-ARCHITECTURE.md](01-CURRENT-ARCHITECTURE.md) - Анализ текущей монолитной архитектуры
- [02-TARGET-ARCHITECTURE.md](02-TARGET-ARCHITECTURE.md) - Целевая двухпроцессная архитектура
- [03-TRANSPORT-LAYER.md](03-TRANSPORT-LAYER.md) - Абстрактный транспортный интерфейс и протокол сообщений
- [04-SERVICE-BRIDGE.md](04-SERVICE-BRIDGE.md) - Мост на стороне сервиса (ServiceBridge)
- [05-MIRROR-MANAGERS.md](05-MIRROR-MANAGERS.md) - Зеркальные менеджеры на стороне GUI
- [06-GUI-BRIDGE.md](06-GUI-BRIDGE.md) - Мост на стороне GUI (GuiBridge)
- [07-WEB3-ADAPTATION.md](07-WEB3-ADAPTATION.md) - Адаптация модуля Web3 и Web3DataManager
- [08-NOTIFICATION-QUEUE.md](08-NOTIFICATION-QUEUE.md) - Очередь нотификаций с историей
- [09-SEQUENCE-DIAGRAMS.md](09-SEQUENCE-DIAGRAMS.md) - Подробные диаграммы последовательностей для всех потоков
- [10-IMPLEMENTATION-PHASES.md](10-IMPLEMENTATION-PHASES.md) - Поэтапный план реализации
