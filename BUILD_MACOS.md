# macOS Bundle Build Instructions

## 🎯 Решение проблемы с Launchpad

Этот документ содержит инструкции по правильной сборке macOS bundle для Cellframe Wallet, которое будет корректно отображаться в Launchpad и открываться как обычное приложение.

## 📋 Что было исправлено

1. **CMake конфигурация**: Добавлен правильный флаг `MACOSX_BUNDLE` к `qt_add_executable`
2. **Info.plist**: Обновлены шаблоны для использования CMake переменных
3. **Bundle properties**: Настроены все необходимые свойства bundle
4. **Права доступа**: Добавлены post-build команды для правильной настройки прав
5. **Упаковочный скрипт**: Исправлено имя bundle в скрипте упаковки

## 🛠 Сборка

### Шаг 1: Очистка предыдущих сборок
```bash
# Удалите все предыдущие build директории
rm -rf build*
rm -rf CMakeCache.txt
```

### Шаг 2: Конфигурация CMake
```bash
# Настройте переменные окружения (если необходимо)
export QT_ROOT=/path/to/Qt/6.x.x/macos
export CMAKE_PREFIX_PATH=$QT_ROOT

# Создайте build директорию
mkdir build && cd build

# Конфигурируйте проект
cmake .. -G Ninja
# или
cmake .. -G "Unix Makefiles"
```

### Шаг 3: Сборка
```bash
# Соберите проект
ninja Cellframe-Wallet
# или
make Cellframe-Wallet
```

### Шаг 4: Проверка bundle
```bash
# Запустите тестовый скрипт
../utils/test_macos_bundle.sh

# Или укажите путь к bundle явно
../utils/test_macos_bundle.sh ./Cellframe-Wallet.app
```

## ✅ Проверка результата

После успешной сборки у вас должна быть структура:

```
Cellframe-Wallet.app/
├── Contents/
│   ├── Info.plist          # Информация о приложении
│   ├── MacOS/
│   │   └── Cellframe-Wallet # Исполняемый файл (должен быть +x)
│   └── Resources/
│       ├── icon_macos.icns  # Иконка приложения
│       └── qt.conf          # Конфигурация Qt
```

## 🧪 Тестирование

### Автоматическое тестирование
```bash
./utils/test_macos_bundle.sh
```

### Ручное тестирование

1. **Копирование в Applications:**
   ```bash
   cp -R build/Cellframe-Wallet.app /Applications/
   ```

2. **Тест через Finder:**
   - Откройте Finder
   - Перейдите в `/Applications/`
   - Найдите `Cellframe Wallet`
   - Дважды кликните - должно открыться приложение, а не папка

3. **Тест через Launchpad:**
   - Откройте Launchpad
   - Найдите `Cellframe Wallet`
   - Кликните - должно запуститься приложение

4. **Тест через терминал:**
   ```bash
   open /Applications/Cellframe-Wallet.app
   ```

## 🔧 Устранение неполадок

### Проблема: Bundle открывается как папка

**Причины:**
- Отсутствует исполняемый файл в `Contents/MacOS/`
- Неправильные права доступа на исполняемый файл
- Некорректный `Info.plist`
- Неправильное имя исполняемого файла

**Решение:**
1. Запустите `utils/test_macos_bundle.sh`
2. Проверьте вывод CMake на предмет ошибок
3. Убедитесь, что все исправления применены

### Проблема: Иконка не отображается

**Причины:**
- Отсутствует файл `icon_macos.icns`
- Неправильный путь к иконке в `Info.plist`

**Решение:**
```bash
# Проверьте наличие иконки
ls -la CellframeWallet/GUI/appIcons/icon_macos.icns

# Проверьте содержимое bundle
ls -la build/Cellframe-Wallet.app/Contents/Resources/
```

### Проблема: Приложение не запускается

**Причины:**
- Отсутствуют Qt frameworks
- Неправильные пути к библиотекам

**Решение:**
```bash
# Проверьте зависимости
otool -L build/Cellframe-Wallet.app/Contents/MacOS/Cellframe-Wallet

# Используйте macdeployqt для упаковки зависимостей
$QT_ROOT/bin/macdeployqt build/Cellframe-Wallet.app
```

## 📦 Упаковка для распространения

После успешной сборки и тестирования:

```bash
# Используйте обновленный скрипт упаковки
./prod_build/packaging/osx.sh build dist out
```

## 🎉 Результат

После выполнения всех шагов:

✅ **Cellframe Wallet появится в Launchpad с правильной иконкой**  
✅ **При клике откроется приложение, а не папка**  
✅ **Приложение будет работать как обычное macOS приложение**

---

*Если у вас остались проблемы, запустите диагностический скрипт и поделитесь его выводом:*
```bash
./utils/test_macos_bundle.sh > bundle_diagnosis.txt 2>&1
``` 