# 🚀 Smart Layered Context - CLI Установка

## 🔧 Установка на разных платформах

### 🐧 Linux / macOS
```bash
# Используйте оригинальный bash скрипт
./slc help
```

### 🪟 Windows

#### Вариант 1: Command Prompt (CMD)
```cmd
REM Используйте .bat версию
slc.bat help
```

#### Вариант 2: PowerShell
```powershell
# Используйте .ps1 версию
.\slc.ps1 help
```

#### Вариант 3: Git Bash / WSL
```bash
# Используйте bash версию
./slc help
```

## 📋 Требования

- **Python 3.x** (обязательно)
- **Структура проекта СЛК** в `.context/`

## 🎯 Быстрый старт

1. **Проверьте установку:**
   ```bash
   # Linux/macOS
   ./slc status
   
   # Windows CMD
   slc.bat status
   
   # Windows PowerShell
   .\slc.ps1 status
   ```

2. **Посмотрите доступные команды:**
   ```bash
   ./slc help           # Linux/macOS
   slc.bat help         # Windows CMD
   .\slc.ps1 help       # Windows PowerShell
   ```

3. **Загрузите базовый контекст:**
   ```bash
   ./slc load-context "базовый старт"
   ```

## 🔍 Основные команды

- `./slc list` - показать активные задачи
- `./slc templates` - показать доступные шаблоны
- `./slc status` - проверить состояние системы
- `./slc help` - показать все команды

## 🐛 Устранение неполадок

### Ошибка: "CLI скрипт не найден"
- Убедитесь, что находитесь в корне проекта СЛК
- Проверьте наличие `.context/tools/scripts/slc_cli.py`

### Ошибка: "Python не найден"
- Установите Python 3.x
- Убедитесь, что Python доступен в PATH

### Windows: Скрипт не запускается
- Убедитесь, что используете правильную версию:
  - `.bat` для CMD
  - `.ps1` для PowerShell
  - без расширения для Git Bash

## 📞 Поддержка

Если возникли проблемы:
1. Запустите `./slc status` для диагностики
2. Проверьте требования к системе
3. Используйте `./slc help [команда]` для справки по конкретной команде 