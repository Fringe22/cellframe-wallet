# Cellframe Wallet Plugins

## ⚠️ Требования для работы плагинов

Для работы плагинов требуется **PyOtherSide**:
- 📖 Подробная инструкция по установке: [PYOTHERSIDE_SETUP.md](../PYOTHERSIDE_SETUP.md)
- 🔧 Автоматическая конфигурация встроена в Cellframe Wallet
- ✅ Поддерживает MSYS2, официальную Qt, Anaconda

## 📋 Описание

Эта папка содержит готовые для распространения плагины для Cellframe Wallet, использующие новую архитектуру с прямым доступом к cellframe-node-cli.

## 📦 Доступные плагины

### 1. Balance Checker
- **Описание:** Проверка балансов кошельков в реальном времени
- **Категория:** Кошельки
- **Файл:** `balance_checker.zip`

### 2. Token Viewer
- **Описание:** Просмотр и поиск токенов в сетях Cellframe
- **Категория:** Токены
- **Файл:** `token_viewer.zip`

### 3. Transaction History
- **Описание:** Просмотр истории транзакций с детальной информацией
- **Категория:** Транзакции
- **Файл:** `transaction_history.zip`

## 🎯 Новая архитектура

Все плагины используют новую архитектуру:
- **QML UI** - современный интерфейс
- **PyOtherSide** - интеграция с Python
- **Python модули** - прямой доступ к CLI
- **cellframe-node-cli** - локальная работа без сетевых запросов

## 🚀 Развертывание плагинов в системе

### Для разработчиков (локальная установка):
Чтобы установить плагины в системную папку Cellframe Wallet:

```powershell
# Windows PowerShell
.\deploy_plugins.ps1

# Windows CMD
deploy_plugins.bat
```

Скрипты скопируют плагины в папку `C:\Users\Public\Documents\Cellframe-Wallet\dapps\`

## 📥 Установка плагинов

### Для пользователей:
1. Скачайте zip-архив нужного плагина
2. Откройте Cellframe Wallet
3. Перейдите в раздел dApps
4. Нажмите "Установить плагин"
5. Выберите скачанный zip-файл
6. Перезапустите кошелек

### Для разработчиков:
1. Распакуйте архив в папку разработки
2. Изучите структуру и код
3. Модифицируйте под свои нужды
4. Упакуйте обратно в zip

## 🛠️ Создание zip-архивов

### Автоматический способ:
```powershell
# Windows PowerShell
.\create_archives.ps1

# Windows CMD
create_archives.bat
```

### Ручной способ:
```powershell
# Windows PowerShell
Compress-Archive -Path balance_checker -DestinationPath balance_checker.zip
Compress-Archive -Path token_viewer -DestinationPath token_viewer.zip
Compress-Archive -Path transaction_history -DestinationPath transaction_history.zip
```

```bash
# Linux/macOS
zip -r balance_checker.zip balance_checker/
zip -r token_viewer.zip token_viewer/
zip -r transaction_history.zip transaction_history/
```

## 📤 Размещение на dapps.cellframe.net

### Структура файлов для загрузки:
```
balance_checker.zip          # Архив плагина
balance_checker_icon.png     # Иконка 512x512
balance_checker_screen1.png  # Скриншот 1
balance_checker_screen2.png  # Скриншот 2
balance_checker_info.json    # Метаданные для каталога
```

### Пример balance_checker_info.json:
```json
{
    "name": "Balance Checker",
    "version": "1.0.0",
    "description": "Проверка балансов кошельков в реальном времени",
    "author": "Cellframe Team",
    "category": "wallet",
    "tags": ["wallet", "balance", "monitoring"],
    "download_url": "balance_checker.zip",
    "icon_url": "balance_checker_icon.png",
    "screenshots": [
        "balance_checker_screen1.png",
        "balance_checker_screen2.png"
    ],
    "requirements": {
        "cellframe_version": ">=5.0.0",
        "pyotherside": ">=1.5.0"
    },
    "license": "MIT",
    "homepage": "https://cellframe.net"
}
```

## 🔧 Структура плагина

### Обязательные файлы:
- `main.qml` - главный файл интерфейса
- `plugin.json` - метаданные плагина
- `README.md` - документация

### Рекомендуемые файлы:
- `icon.png` - иконка плагина
- `components/` - дополнительные QML компоненты
- `python/` - Python модули (если нужны)

## 🎨 Дизайн-система

### Цветовая палитра Cellframe:
- **Основной фон:** `#1A1B23`
- **Вторичный фон:** `#2A2D3A`
- **Акцент:** `#00D4FF`
- **Текст:** `#FFFFFF`
- **Подтекст:** `#8A8A8A`
- **Успех:** `#00FF94`
- **Предупреждение:** `#FFB2600`
- **Ошибка:** `#FF5555`

### Размеры и отступы:
- **Радиус:** `8px` для мелких элементов, `10px` для панелей
- **Отступы:** `15px` внутри панелей, `20px` между секциями
- **Шрифты:** `28px` заголовки, `18px` подзаголовки, `14px` основной текст

## 🧪 Тестирование плагинов

### Перед публикацией:
1. Проверьте работу на всех поддерживаемых ОС
2. Убедитесь в корректности всех Python зависимостей
3. Протестируйте с реальными данными узла
4. Проверьте responsive дизайн
5. Убедитесь в отсутствии ошибок в консоли

### Тестовые сценарии:
- Установка/удаление плагина
- Работа с пустыми данными
- Обработка ошибок сети
- Производительность при большом объеме данных

## 📊 Метрики качества

### Производительность:
- Время загрузки < 3 секунд
- Отзывчивость интерфейса
- Минимальное потребление ресурсов

### Юзабилити:
- Интуитивный интерфейс
- Понятные сообщения об ошибках
- Соответствие дизайн-системе Cellframe

## 🔄 Обновления плагинов

### Версионирование:
- Используйте семантическое версионирование (semver)
- Обновляйте version в plugin.json
- Добавляйте changelog в README

### Обратная совместимость:
- Сохраняйте совместимость API
- Предупреждайте о breaking changes
- Обеспечивайте плавные миграции

## 📞 Поддержка

### Для пользователей:
- Документация в каждом плагине
- Форум сообщества Cellframe
- Техническая поддержка

### Для разработчиков:
- Исходный код доступен 