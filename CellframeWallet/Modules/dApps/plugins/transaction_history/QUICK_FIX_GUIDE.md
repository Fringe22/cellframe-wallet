# Быстрое исправление TypeError в PyOtherSide

## 🚨 Если видите ошибку TypeError: Type error

### Симптом:
```
Remote node function returned: [TypeError: Type error, TypeError: Type error, ...]
No transactions received from remote node
```

### 🔧 Быстрое решение (3 шага):

#### Шаг 1: Диагностика
1. **Откройте плагин Transaction History**
2. **Нажмите кнопку "Тест"** (желтая кнопка)
3. **Откройте консоль разработчика** (F12)

#### Шаг 2: Проверка статуса
Найдите в консоли:
```javascript
PyOtherSide диагностика: {
  "version_info": {
    "is_fixed": true/false  // ← Смотрите сюда!
  }
}
```

#### Шаг 3: Исправление
- **Если `"is_fixed": true`** → Все исправлено, попробуйте снова
- **Если `"is_fixed": false`** → Нажмите **красную кнопку "Перезагрузить"**

## ✅ После перезагрузки:

1. **Выберите кошелек** (например, "12323")
2. **Выберите сеть** ("Backbone")
3. **Нажмите "Обновить"**
4. **Транзакции должны загрузиться** без ошибок

## 🎯 Ожидаемый результат:

### ✅ Правильно:
```
Remote node function returned: [
  {"hash": "0x5E76CB...", "type": "IN", "amount": "0.1", "token": "CELL"},
  {"hash": "0x66920...", "type": "OUT", "amount": "1.0", "token": "CELL"}
]
Loaded 2 transactions from remote node
```

### ❌ Неправильно:
```
Remote node function returned: [TypeError: Type error, TypeError: Type error, ...]
No transactions received from remote node
```

## 🆘 Если не помогает:

1. **Перезапустите** Cellframe Wallet полностью
2. **Откройте** плагин Transaction History снова
3. **Попробуйте** загрузить транзакции

## 📞 Техническая поддержка:

**Проблема:** Кэширование модулей PyOtherSide  
**Решение:** Принудительная перезагрузка через кнопку "Перезагрузить"  
**Статус:** ✅ Исправлено в версии 1.5.1+

---

**🎉 После исправления плагин работает стабильно!** 