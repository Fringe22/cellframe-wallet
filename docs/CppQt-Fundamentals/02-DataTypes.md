# Типы данных в C++ и Qt

> [!note] Навигация
> ← [[01-Memory|Память]] | [[README|Оглавление]] | **Типы данных** | [[03-ClassMembers|Члены классов]] →

---

## Примитивные типы C++

Это базовые «кирпичики», из которых строится всё остальное. Каждый тип занимает определённое количество байт в памяти. Выбор типа влияет на:
- **Сколько памяти** займёт переменная
- **Какие значения** она может хранить
- **Как быстро** процессор с ней работает (процессор работает быстрее всего с типами, равными размеру его регистра — 4 или 8 байт)

### Целые числа

| Тип | Размер | Диапазон (примерно) | Пример |
|-----|--------|---------------------|--------|
| `bool` | 1 байт | `true` / `false` | `bool ok = true;` |
| `char` | 1 байт | -128 … 127 | `char c = 'A';` |
| `short` | 2 байта | -32 768 … 32 767 | `short s = 1000;` |
| `int` | 4 байта | -2.1 млрд … 2.1 млрд | `int x = 42;` |
| `long long` | 8 байт | ±9.2 × 10¹⁸ | `long long big = 999999999LL;` |

### Числа с плавающей точкой

| Тип | Размер | Точность | Пример |
|-----|--------|----------|--------|
| `float` | 4 байта | ~7 значащих цифр | `float f = 3.14f;` |
| `double` | 8 байт | ~15 значащих цифр | `double d = 3.14159265;` |

> [!warning] Подводные камни float и double
> Числа с плавающей точкой хранятся в двоичной системе, поэтому многие десятичные дроби (например, 0.1) хранятся **приблизительно**:
> ```cpp
> float a = 0.1f + 0.2f;
> // a НЕ равно 0.3! a == 0.30000001192...
>
> // Поэтому НИКОГДА не сравнивай float/double через ==
> if(a == 0.3f) { }  // Плохо — может не сработать
>
> // Правильно — сравнивай с допуском (epsilon):
> if(qAbs(a - 0.3f) < 0.0001f) { }  // Хорошо
> // Или используй qFuzzyCompare из Qt:
> if(qFuzzyCompare(a, 0.3f)) { }
> ```
> Для финансовых расчётов (деньги, токены) **не используй** float/double — используй целые числа (центы вместо долларов) или специальные библиотеки.

### Беззнаковые типы

Добавляешь `unsigned` — получаешь только положительные значения, но вдвое больший диапазон:

```cpp
unsigned int count = 100;    // 0 … 4 294 967 295
unsigned char byte = 255;    // 0 … 255
```

> [!warning] Внимание
> Вычитание из `unsigned` может дать огромное число вместо отрицательного:
> ```cpp
> unsigned int a = 5;
> unsigned int b = 10;
> unsigned int result = a - b; // НЕ -5, а 4 294 967 291!
> ```

---

## Типы Qt с фиксированным размером

Стандартные типы C++ могут иметь **разный размер** на разных платформах. Например, `long` — это 4 байта на Windows, но 8 байт на Linux/macOS. Это делает код непортабельным: программа, написанная на Linux, может сломаться на Windows. Qt предоставляет типы с **гарантированным размером**, которые одинаковы на всех платформах:

| Qt тип | Размер | Аналог C++ |
|--------|--------|------------|
| `qint8` | 1 байт | `signed char` |
| `quint8` | 1 байт | `unsigned char` |
| `qint16` | 2 байта | `short` |
| `quint16` | 2 байта | `unsigned short` |
| `qint32` | 4 байта | `int` |
| `quint32` | 4 байта | `unsigned int` |
| `qint64` | 8 байт | `long long` |
| `quint64` | 8 байт | `unsigned long long` |
| `qreal` | 8 байт* | `double` |
| `qsizetype` | 4/8 байт | `ssize_t` |

> [!tip] Совет
> Используй Qt-типы (`qint32`, `qint64`) когда важен **точный размер** — например, в сетевых протоколах или бинарных форматах. Для обычной логики подойдёт и `int`.

---

## QString — строки в Qt

`QString` — основной строковый тип в Qt. Хранит текст в формате **UTF-16** (2 байта на символ, 4 байта для символов за пределами BMP), поддерживает любые символы (включая кириллицу, иероглифы и эмодзи).

`QString` использует **implicit sharing** (copy-on-write) — копирование строки не копирует данные, пока одна из копий не будет изменена. Это делает передачу `QString` по значению дешёвой. Тем не менее, привычка передавать по `const &` — хорошая практика.

В отличие от `std::string` (который хранит текст в UTF-8 или системной кодировке), `QString` **всегда** UTF-16. Это гарантирует корректную работу с любым языком без сюрпризов с кодировками.

```cpp
QString greeting = "Привет, мир!";
QString name = QString("User_%1_%2").arg(42).arg("test");
// name == "User_42_test"

// Длина строки
int len = greeting.length(); // 12

// Поиск подстроки
bool found = greeting.contains("мир"); // true

// Разбиение
QStringList parts = QString("one,two,three").split(",");
// parts == {"one", "two", "three"}
```

### Мультиаргумент `arg`

```cpp
// Так делать правильно — один вызов arg с несколькими аргументами:
QString msg = QString("Файл %1 содержит %2 строк, размер %3 КБ")
    .arg(fileName, QString::number(lineCount), QString::number(sizeKb));

// Или цепочкой (тоже допустимо):
QString msg2 = QString("x=%1 y=%2").arg(x).arg(y);
```

> [!tip] Совет
> При использовании `arg()` с несколькими аргументами предпочитай мультиаргументный вариант — это и быстрее, и безопаснее.

### Конвертация QString

```cpp
// QString → int
QString numStr = "123";
int num = numStr.toInt();       // 123

// int → QString
QString str = QString::number(42);

// QString → std::string
std::string stdStr = greeting.toStdString();

// std::string → QString
QString fromStd = QString::fromStdString(stdStr);

// QString → QByteArray (UTF-8)
QByteArray bytes = greeting.toUtf8();
```

---

## QByteArray — сырые байты

`QByteArray` — массив байтов. Используется для работы с бинарными данными, сетевыми пакетами, кодировками. Как и `QString`, использует implicit sharing.

```cpp
QByteArray data = "Hello";          // Из строкового литерала
QByteArray binary;
binary.append(char(0x00));          // Бинарные данные
binary.append(char(0xFF));

// Base64
QByteArray encoded = data.toBase64();       // "SGVsbG8="
QByteArray decoded = QByteArray::fromBase64(encoded); // "Hello"
```

**Отличие от `QString`:** `QByteArray` хранит «сырые» байты, `QString` — текст в UTF-16. Не путай их.

---

## QVariant — универсальный контейнер

`QVariant` может хранить значение **любого типа**. Используется в Qt для передачи данных между компонентами (модели, свойства QML и т.д.).

```cpp
QVariant v1 = 42;
QVariant v2 = "Hello";
QVariant v3 = 3.14;
QVariant v4 = QStringList{"a", "b", "c"};

// Извлечение значения
int num = v1.toInt();           // 42
QString str = v2.toString();    // "Hello"
double d = v3.toDouble();       // 3.14

// Проверка типа
if(v1.typeId() == QMetaType::Int)
    qDebug() << "Это int";

// Проверка валидности
if(v1.isValid() && v1.canConvert<int>())
    int x = v1.value<int>();
```

> [!warning] Внимание
> `QVariant` удобен, но теряет типобезопасность. Старайся использовать конкретные типы и прибегай к `QVariant` только там, где этого требует API (модели, properties).

---

## Ключевое слово `auto`

`auto` позволяет компилятору **самому определить тип** переменной по правой части выражения:

```cpp
auto x = 42;              // int
auto name = QString("Qt"); // QString
auto list = QStringList{"a", "b"}; // QStringList
auto ptr = new QWidget();  // QWidget*

// Особенно полезно с итераторами:
QMap<QString, int> map;
auto it = map.begin(); // QMap<QString, int>::iterator
// Без auto пришлось бы писать:
// QMap<QString, int>::iterator it = map.begin();
```

> [!tip] Совет
> Используй `auto`, когда тип очевиден из правой части. Не используй, когда тип неочевиден — это ухудшает читаемость.

```cpp
auto result = processData();  // Плохо — непонятно, какой тип
TransactionResult result = processData();  // Хорошо — тип виден явно
```

---

## Приведение типов (casting)

В C++ есть несколько способов привести одно значение к другому типу. Старый Си-стиль (`(int)d`) работает, но **опасен** — он не проверяет корректность преобразования и может молча сделать что-то неправильное. В C++ вместо него есть четыре явных каста, каждый для своей задачи.

### C-style cast (старый стиль) — не используй

```cpp
double d = 3.14;
int x = (int)d;  // Работает, но опасно — нет проверок
// Компилятор не предупредит, даже если преобразование бессмысленно
```

### C++ касты — используй их

#### `static_cast` — безопасное преобразование между совместимыми типами

```cpp
double d = 3.14;
int x = static_cast<int>(d);  // 3 — отбрасывает дробную часть

// Приведение enum к int
enum Color { Red, Green, Blue };
int colorNum = static_cast<int>(Green); // 1
```

#### `dynamic_cast` — безопасное приведение в иерархии классов

```cpp
class Base { virtual ~Base() {} };
class Derived : public Base { };

Base *base = new Derived();
Derived *derived = dynamic_cast<Derived*>(base);
if(derived)
{
    // Успешно — base действительно указывал на Derived
}
else
{
    // Неудача — base указывал на другой тип
}
```

#### `qobject_cast` — Qt аналог `dynamic_cast` для QObject

```cpp
QObject *obj = new QPushButton("Click");
QPushButton *btn = qobject_cast<QPushButton*>(obj);
if(btn)
{
    btn->setText("Found!");
}
```

> [!tip] Совет
> `qobject_cast` работает быстрее `dynamic_cast`, потому что использует мета-объектную систему Qt вместо RTTI. Используй его для любых QObject-наследников.

Подробнее о кастовании в контексте наследования — см. [[04-Inheritance|Наследование]].

---

## Итого

| Когда | Какой тип |
|-------|----------|
| Обычное целое число | `int` |
| Точный размер (сеть, протоколы) | `qint32`, `qint64` |
| Строка текста | `QString` |
| Сырые байты | `QByteArray` |
| Универсальное значение | `QVariant` |
| Тип очевиден из контекста | `auto` |

---

> [!note] Навигация
> ← [[01-Memory|Память]] | [[README|Оглавление]] | **Типы данных** | [[03-ClassMembers|Члены классов]] →
