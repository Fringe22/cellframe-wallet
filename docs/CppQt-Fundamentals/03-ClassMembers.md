# Члены классов

> [!note] Навигация
> ← [[02-DataTypes|Типы данных]] | [[README|Оглавление]] | **Члены классов** | [[04-Inheritance|Наследование]] →

---

## Что такое класс

Класс — это «чертёж» (blueprint), описывающий данные (поля) и поведение (методы) объекта. Класс сам по себе не занимает память в runtime — память занимают **объекты** (экземпляры класса). Можно создать сколько угодно объектов одного класса, и каждый будет иметь свою копию полей.

```cpp
class Car
{
public:
    void drive();          // метод (поведение)

private:
    QString m_brand;       // поле (данные)
    int m_speed = 0;       // поле с инициализацией по умолчанию
};
```

Объект — это конкретный экземпляр класса:

```cpp
Car myCar;         // объект на стеке
Car *yourCar = new Car();  // объект в куче
```

---

## Модификаторы доступа

Модификаторы определяют, **кто** может обращаться к членам класса. Это механизм **инкапсуляции** — одного из столпов ООП. Зачем нужна инкапсуляция? Она позволяет **скрыть внутреннюю реализацию** и оставить снаружи только то, что нужно пользователю класса. Если кто-то изменит `private` поле напрямую, минуя логику класса, объект может оказаться в некорректном состоянии.

| Модификатор | Сам класс | Наследники | Внешний код |
|-------------|-----------|------------|-------------|
| `public` | да | да | да |
| `protected` | да | да | нет |
| `private` | да | нет | нет |

```cpp
class Animal
{
public:
    QString name() const { return m_name; }  // Доступен всем

protected:
    void breathe() { }   // Доступен наследникам

private:
    QString m_name;       // Доступен только внутри Animal
};

class Dog : public Animal
{
    void bark()
    {
        breathe();        // OK — protected доступен в наследнике
        // m_name = "Rex"; // ОШИБКА — private недоступен
        // Но можно через публичный метод:
        // name();         // OK — public доступен
    }
};

void external()
{
    Animal a;
    a.name();         // OK — public
    // a.breathe();   // ОШИБКА — protected
    // a.m_name;      // ОШИБКА — private
}
```

> [!tip] Совет
> В Qt принято давать полям префикс `m_` (от «member»), а публичные методы-аксессоры называть без префикса:
> ```cpp
> private:
>     QString m_name;
> public:
>     QString name() const { return m_name; }
>     void setName(const QString &name) { m_name = name; }
> ```

---

## Поля класса

Поля (member variables) — это данные, которые хранит каждый объект.

### Инициализация полей

Есть три способа инициализировать поля:

#### 1. Значение по умолчанию (in-class initializer)

```cpp
class Config
{
private:
    int m_timeout = 5000;          // Значение по умолчанию
    QString m_host = "localhost";
    bool m_debug = false;
};
```

#### 2. Список инициализации конструктора (рекомендуемый)

```cpp
class Config
{
public:
    Config(int timeout, const QString &host)
        : m_timeout(timeout)    // Список инициализации
        , m_host(host)          // Каждое поле через запятую
        , m_debug(false)
    {
        // Тело конструктора — для дополнительной логики
    }

private:
    int m_timeout;
    QString m_host;
    bool m_debug;
};
```

#### 3. Присваивание в теле конструктора (менее эффективно)

```cpp
Config(int timeout, const QString &host)
{
    m_timeout = timeout;  // Сначала создаётся по умолчанию, потом присваивается
    m_host = host;        // Для QString это лишняя работа
}
```

> [!warning] Внимание
> Список инициализации **создаёт** объект сразу с нужным значением. Присваивание в теле конструктора **сначала создаёт** объект по умолчанию, **потом перезаписывает**. Для сложных типов (вроде `QString`) это двойная работа.

> [!tip] Совет
> Всегда предпочитай список инициализации. Он обязателен для `const` полей и ссылок.

---

## Методы класса

### Обычные методы

```cpp
class Calculator
{
public:
    int add(int a, int b)
    {
        m_lastResult = a + b;
        return m_lastResult;
    }

    int lastResult() const  // const-метод — не меняет объект
    {
        return m_lastResult;
    }

private:
    int m_lastResult = 0;
};
```

Подробнее о `const` методах — см. [[10-ConstMembers|Константные члены]].

---

## Конструкторы — подробно

Конструктор — это специальный метод, который вызывается **автоматически** при создании объекта. Его задача — привести объект в корректное начальное состояние. Имя конструктора совпадает с именем класса, и у него **нет возвращаемого типа** (даже не `void`).

У одного класса может быть **несколько конструкторов** (перегрузка), и компилятор выберет нужный по аргументам.

### 1. Конструктор по умолчанию (Default Constructor)

Конструктор **без параметров**. Вызывается, когда объект создаётся без аргументов. Если ты не написал **ни одного** конструктора — компилятор сгенерирует конструктор по умолчанию автоматически. Но если ты написал хотя бы один конструктор с параметрами — автоматический конструктор по умолчанию **не генерируется**.

```cpp
class Widget
{
public:
    Widget()     // Конструктор по умолчанию
    {
        qDebug() << "Widget created";
    }

private:
    int m_width = 100;   // Поля инициализируются значениями по умолчанию
    int m_height = 50;
};

Widget w;         // Вызывается Widget()
Widget *p = new Widget();  // Тоже Widget()
```

Можно попросить компилятор сгенерировать конструктор по умолчанию явно:

```cpp
class Config
{
public:
    Config() = default;  // «Сгенерируй за меня»
    Config(int timeout);  // Параметризованный — без = default выше не было бы Config()
};
```

Или явно запретить:

```cpp
class Singleton
{
public:
    Singleton() = delete;  // Нельзя создать объект по умолчанию
};
// Singleton s;  // ОШИБКА КОМПИЛЯЦИИ
```

### 2. Параметризованный конструктор

Конструктор **с параметрами**. Позволяет задать начальное состояние объекта при создании.

```cpp
class Connection
{
public:
    Connection(const QString &host, int port)
        : m_host(host)
        , m_port(port)
    {
        qDebug() << "Connecting to" << m_host << ":" << m_port;
    }

private:
    QString m_host;
    int m_port;
};

Connection conn("localhost", 8080);  // Вызывается Connection(QString, int)
```

> [!warning] Внимание
> Если есть параметризованный конструктор, но нет конструктора по умолчанию — создать объект без аргументов **нельзя**:
> ```cpp
> class Strict
> {
> public:
>     Strict(int value) : m_value(value) {}
> private:
>     int m_value;
> };
>
> Strict a(42);  // OK
> // Strict b;   // ОШИБКА — нет конструктора по умолчанию
> ```

### 3. Копирующий конструктор (Copy Constructor)

Создаёт **новый объект** как копию существующего. Принимает `const &` на объект того же типа.

**Когда вызывается:**
- `Buffer b2 = b1;` — инициализация копией
- `Buffer b2(b1);` — явный вызов
- Передача объекта **по значению** в функцию: `void fn(Buffer buf)`
- Возврат объекта **по значению** из функции (если компилятор не применил RVO)

```cpp
class Buffer
{
public:
    Buffer(size_t size)
        : m_data(new char[size])
        , m_size(size)
    {
        std::memset(m_data, 0, m_size);
    }

    // Copy constructor — глубокая копия
    Buffer(const Buffer &other)
        : m_data(new char[other.m_size])  // Выделяем НОВЫЙ буфер
        , m_size(other.m_size)
    {
        std::memcpy(m_data, other.m_data, m_size);  // Копируем данные
        qDebug() << "Copy:" << m_size << "bytes copied";
        // Дорого: new + memcpy. Для буфера в 1 МБ — ~500 мкс
    }

    ~Buffer()
    {
        delete[] m_data;
    }

private:
    char *m_data = nullptr;
    size_t m_size = 0;
};

Buffer original(1024);
Buffer copy = original;  // Copy constructor → новый буфер 1024 байт
```

> [!warning] Почему нужна глубокая копия
> Если не написать копирующий конструктор для класса с указателями, компилятор сгенерирует **поверхностную копию** (shallow copy) — просто скопирует значения полей. Два объекта будут указывать на **один и тот же** буфер в куче:
> ```
> original.m_data ──→ [данные в куче]
> copy.m_data ────────↗  (оба указывают сюда!)
> ```
> При удалении первого объекта буфер освободится, а второй объект получит **dangling pointer** — обращение к нему = краш. Глубокая копия создаёт **свой** буфер для каждого объекта.

### 4. Перемещающий конструктор (Move Constructor)

Появился в C++11. Вместо копирования данных **«крадёт»** их у временного объекта. Принимает `&&` (rvalue reference).

**Когда вызывается:**
- `Buffer b2 = std::move(b1);` — явное перемещение
- Возврат локального объекта из функции: `return buffer;`
- Передача временного объекта: `fn(Buffer(1024));`

```cpp
class Buffer
{
public:
    // ... (конструктор и copy constructor как выше) ...

    // Move constructor — перемещение
    Buffer(Buffer &&other) noexcept
        : m_data(other.m_data)    // Забираем указатель
        , m_size(other.m_size)
    {
        other.m_data = nullptr;   // Обнуляем источник, чтобы его деструктор
        other.m_size = 0;         // не освободил наши данные
        qDebug() << "Move: zero-copy, just pointer swap";
        // Дёшево: копирование двух чисел. Для буфера в 1 МБ — ~2 нс (а не 500 мкс!)
    }
};

Buffer createBuffer()
{
    Buffer tmp(1024 * 1024);  // 1 МБ
    return tmp;               // Move constructor (или RVO — см. ниже)
}

Buffer buf = createBuffer();  // Данные перемещены, а не скопированы
```

> [!tip] Что такое `std::move`
> `std::move` — это не перемещение! Это просто **приведение типа** к rvalue reference (`&&`). Оно говорит компилятору: «этот объект мне больше не нужен, можешь забрать его внутренности». Реальное перемещение делает move constructor.
> ```cpp
> Buffer a(1024);
> Buffer b = std::move(a);  // a больше не владеет данными! a.m_data == nullptr
> // Использовать a после std::move — опасно (содержимое unspecified)
> ```

> [!note] RVO (Return Value Optimization)
> Современные компиляторы часто **вообще не вызывают** ни копирующий, ни перемещающий конструктор при возврате из функции. Вместо этого объект создаётся прямо в месте назначения — это называется RVO (Return Value Optimization) или NRVO (Named RVO). В C++17 это гарантировано для временных объектов.

### 5. Делегирующий конструктор

Один конструктор может вызвать **другой конструктор** того же класса, чтобы не дублировать код инициализации.

```cpp
class Server
{
public:
    Server(const QString &host, int port, bool ssl)
        : m_host(host)
        , m_port(port)
        , m_ssl(ssl)
    {
        initialize();  // Общая логика инициализации
    }

    // Делегирует к основному конструктору
    Server(const QString &host, int port)
        : Server(host, port, false)  // Вызываем другой конструктор
    {
        // Можно добавить дополнительную логику
    }

    // Делегирует к конструктору с двумя параметрами
    Server()
        : Server("localhost", 8080)  // Цепочка делегирования
    {
    }

private:
    QString m_host;
    int m_port;
    bool m_ssl;

    void initialize() { /* ... */ }
};

Server s1;                       // → Server() → Server("localhost", 8080) → Server("localhost", 8080, false)
Server s2("myhost", 443);       // → Server("myhost", 443) → Server("myhost", 443, false)
Server s3("myhost", 443, true); // → Прямой вызов
```

### 6. Конвертирующий конструктор и `explicit`

Конструктор с **одним параметром** по умолчанию является **конвертирующим** — компилятор может вызвать его неявно для приведения типа. Это часто нежелательно.

```cpp
class Distance
{
public:
    Distance(double meters) : m_meters(meters) {}
    double meters() const { return m_meters; }

private:
    double m_meters;
};

void printDistance(Distance d)
{
    qDebug() << d.meters() << "m";
}

printDistance(42.5);     // OK — компилятор неявно создаст Distance(42.5)
Distance d = 100.0;     // OK — неявная конвертация double → Distance
```

Это может привести к неожиданным ошибкам. Ключевое слово `explicit` запрещает неявную конвертацию:

```cpp
class Distance
{
public:
    explicit Distance(double meters) : m_meters(meters) {}
    double meters() const { return m_meters; }

private:
    double m_meters;
};

// printDistance(42.5);          // ОШИБКА — неявная конвертация запрещена
printDistance(Distance(42.5));   // OK — явное создание
Distance d(100.0);              // OK — явное создание
// Distance d2 = 100.0;         // ОШИБКА — неявная конвертация
```

> [!tip] Совет
> Всегда помечай конструкторы с одним параметром как `explicit`, если только ты **не** хочешь неявной конвертации. Это предотвращает целый класс трудноуловимых ошибок.

### Деструктор

Деструктор вызывается **автоматически** при уничтожении объекта. Подробнее — см. [[01-Memory|Память]].

```cpp
class Connection
{
public:
    ~Connection()
    {
        if(m_socket)
        {
            m_socket->close();
            delete m_socket;
        }
        qDebug() << "Connection destroyed";
    }
};
```

### Сводка: какой конструктор когда вызывается

```cpp
Buffer a(1024);             // Параметризованный конструктор
Buffer b;                   // Конструктор по умолчанию
Buffer c = a;               // Копирующий конструктор
Buffer d(a);                // Копирующий конструктор (та же семантика)
Buffer e = std::move(a);    // Перемещающий конструктор (a теперь пуст)
Buffer f = createBuffer();  // Перемещающий конструктор или RVO
```

### Правило пяти (Rule of Five)

Если ты определил хотя бы один из пяти специальных методов — **определи все пять**. Иначе компилятор может сгенерировать некорректные версии остальных.

Пять специальных методов:
1. **Деструктор** — `~ClassName()`
2. **Копирующий конструктор** — `ClassName(const ClassName &)`
3. **Копирующий оператор присваивания** — `ClassName& operator=(const ClassName &)`
4. **Перемещающий конструктор** — `ClassName(ClassName &&)`
5. **Перемещающий оператор присваивания** — `ClassName& operator=(ClassName &&)`

```cpp
class Buffer
{
public:
    explicit Buffer(size_t size);

    ~Buffer();                                  // 1. Деструктор
    Buffer(const Buffer &other);                // 2. Copy constructor
    Buffer& operator=(const Buffer &other);     // 3. Copy assignment
    Buffer(Buffer &&other) noexcept;            // 4. Move constructor
    Buffer& operator=(Buffer &&other) noexcept; // 5. Move assignment
};
```

> [!tip] Правило нуля (Rule of Zero)
> Если класс **не** управляет ресурсами напрямую (нет сырых указателей, файловых дескрипторов и т.д.) — **не определяй ни одного** из пяти. Пусть компилятор сгенерирует их все. Это работает, если ты используешь умные указатели и RAII-обёртки:
> ```cpp
> class User
> {
>     QString m_name;                    // QString сам управляет памятью
>     std::unique_ptr<Settings> m_settings; // unique_ptr управляет удалением
>     QList<int> m_scores;               // QList сам управляет памятью
>     // Компилятор сгенерирует корректные деструктор, copy/move — всё работает
> };
> ```

---

## Перегрузка операторов

В C++ можно переопределить поведение операторов (`+`, `-`, `==`, `<<`, `[]` и других) для своих классов. Это позволяет писать интуитивный код — вместо `a.add(b)` просто `a + b`.

### Как это работает

Оператор — это обычная функция с особым именем `operator@`, где `@` — символ оператора. Его можно определить как **метод класса** или как **свободную функцию**.

### Оператор `==` и `!=` (сравнение)

```cpp
class Vector2D
{
public:
    Vector2D(double x, double y) : m_x(x), m_y(y) {}

    // Оператор == как метод класса
    bool operator==(const Vector2D &other) const
    {
        return qFuzzyCompare(m_x, other.m_x)
            && qFuzzyCompare(m_y, other.m_y);
    }

    // != обычно определяют через ==
    bool operator!=(const Vector2D &other) const
    {
        return !(*this == other);
    }

private:
    double m_x, m_y;
};

Vector2D a(1.0, 2.0);
Vector2D b(1.0, 2.0);
if(a == b)   // Вызовет a.operator==(b)
    qDebug() << "Equal!";
```

### Арифметические операторы (`+`, `-`, `*`)

Арифметические операторы обычно определяют как **свободные функции** (чтобы работала коммутативность — `2 * vec` и `vec * 2`). Но сначала определяют составные операторы (`+=`, `-=`) как методы.

```cpp
class Vector2D
{
public:
    Vector2D(double x = 0, double y = 0) : m_x(x), m_y(y) {}

    // Составной оператор += как метод
    Vector2D& operator+=(const Vector2D &other)
    {
        m_x += other.m_x;
        m_y += other.m_y;
        return *this;  // Возвращаем ссылку на себя для цепочки: a += b += c
    }

    Vector2D& operator*=(double scalar)
    {
        m_x *= scalar;
        m_y *= scalar;
        return *this;
    }

    double x() const { return m_x; }
    double y() const { return m_y; }

private:
    double m_x, m_y;
};

// Бинарный + как свободная функция (через +=)
Vector2D operator+(Vector2D lhs, const Vector2D &rhs)
{
    lhs += rhs;     // lhs — копия, можно изменять
    return lhs;
}

// Умножение: vec * scalar
Vector2D operator*(Vector2D vec, double scalar)
{
    vec *= scalar;
    return vec;
}

// Умножение: scalar * vec (коммутативность)
Vector2D operator*(double scalar, Vector2D vec)
{
    vec *= scalar;
    return vec;
}

// Использование:
Vector2D a(1, 2), b(3, 4);
Vector2D c = a + b;         // (4, 6)
Vector2D d = c * 2.0;       // (8, 12)
Vector2D e = 0.5 * d;       // (4, 6)
```

### Оператор присваивания (`=`)

Оператор `=` определяет, что происходит при `a = b` для **уже существующего** объекта `a`. (Не путай с инициализацией `Buffer a = b` — там вызывается конструктор.)

```cpp
class Buffer
{
public:
    // Копирующий оператор присваивания
    Buffer& operator=(const Buffer &other)
    {
        if(this == &other)       // Защита от самоприсваивания: a = a
            return *this;

        delete[] m_data;         // Освобождаем старые данные

        m_size = other.m_size;
        m_data = new char[m_size]; // Выделяем новый буфер
        std::memcpy(m_data, other.m_data, m_size);

        return *this;            // Возвращаем *this для цепочки: a = b = c
    }

    // Перемещающий оператор присваивания
    Buffer& operator=(Buffer &&other) noexcept
    {
        if(this == &other)
            return *this;

        delete[] m_data;         // Освобождаем старые данные

        m_data = other.m_data;   // Забираем чужие данные
        m_size = other.m_size;
        other.m_data = nullptr;  // Обнуляем источник
        other.m_size = 0;

        return *this;
    }

private:
    char *m_data = nullptr;
    size_t m_size = 0;
};

Buffer a(100), b(200);
a = b;               // Copy assignment — a теперь копия b
a = std::move(b);    // Move assignment — a забрал данные b, b пуст
```

> [!warning] Разница между конструктором и оператором присваивания
> ```cpp
> Buffer a(100);
> Buffer b = a;      // Это НЕ присваивание — это КОПИРУЮЩИЙ КОНСТРУКТОР
>                     // (b ещё не существовал, он создаётся)
>
> Buffer c(200);
> c = a;             // Это ОПЕРАТОР ПРИСВАИВАНИЯ
>                     // (c уже существовал, его содержимое заменяется)
> ```

### Оператор `<<` (вывод в поток / qDebug)

Определяется как **свободная функция** (потому что левый операнд — поток, а не наш класс). Часто объявляется как `friend` для доступа к `private` полям.

```cpp
class Vector2D
{
    friend QDebug operator<<(QDebug dbg, const Vector2D &v);
public:
    Vector2D(double x, double y) : m_x(x), m_y(y) {}
private:
    double m_x, m_y;
};

QDebug operator<<(QDebug dbg, const Vector2D &v)
{
    dbg.nospace() << "Vector2D(" << v.m_x << ", " << v.m_y << ")";
    return dbg;
}

// Использование:
Vector2D v(3.0, 4.0);
qDebug() << "Position:" << v;  // "Position: Vector2D(3.0, 4.0)"
```

### Оператор `[]` (индексация)

Обычно определяют **две версии**: const и не-const.

```cpp
class IntArray
{
public:
    explicit IntArray(int size)
        : m_data(new int[size])
        , m_size(size)
    {
        std::memset(m_data, 0, size * sizeof(int));
    }

    // Не-const версия — для чтения и записи
    int& operator[](int index)
    {
        Q_ASSERT(index >= 0 && index < m_size);
        return m_data[index];
    }

    // Const версия — только для чтения
    const int& operator[](int index) const
    {
        Q_ASSERT(index >= 0 && index < m_size);
        return m_data[index];
    }

    ~IntArray() { delete[] m_data; }

private:
    int *m_data;
    int m_size;
};

IntArray arr(10);
arr[3] = 42;                // Вызовет не-const версию (запись)
qDebug() << arr[3];         // Вызовет не-const версию (чтение)

const IntArray &ref = arr;
qDebug() << ref[3];         // Вызовет const версию
// ref[3] = 10;             // ОШИБКА — const версия возвращает const int&
```

### Оператор `()` (функтор)

Позволяет использовать объект **как функцию**. Именно так работают лямбды под капотом (см. [[08-Lambdas|Лямбды]]).

```cpp
class Multiplier
{
public:
    explicit Multiplier(double factor) : m_factor(factor) {}

    double operator()(double value) const
    {
        return value * m_factor;
    }

private:
    double m_factor;
};

Multiplier doubler(2.0);
Multiplier tripler(3.0);

qDebug() << doubler(5);   // 10.0 — объект вызван как функция
qDebug() << tripler(5);   // 15.0

// Можно передавать в алгоритмы:
QList<double> values = {1, 2, 3, 4, 5};
std::transform(values.begin(), values.end(), values.begin(), doubler);
// values: {2, 4, 6, 8, 10}
```

### Операторы сравнения и `<=>` (C++20)

В C++20 появился оператор «spaceship» `<=>`, который позволяет определить **все сравнения** одной строкой:

```cpp
// До C++20 — нужно определить ==, !=, <, >, <=, >= (6 операторов!)
// С C++20:
class Version
{
public:
    int major, minor, patch;

    auto operator<=>(const Version &) const = default;  // Генерирует все 6 операторов!
};

Version a{2, 1, 0};
Version b{2, 0, 5};
qDebug() << (a > b);   // true
qDebug() << (a == b);  // false
```

### Какие операторы можно перегружать

| Группа | Операторы |
|--------|-----------|
| Арифметические | `+` `-` `*` `/` `%` |
| Составные | `+=` `-=` `*=` `/=` `%=` |
| Сравнение | `==` `!=` `<` `>` `<=` `>=` `<=>` |
| Логические | `&&` `\|\|` `!` |
| Битовые | `&` `\|` `^` `~` `<<` `>>` |
| Присваивание | `=` |
| Индексация | `[]` |
| Вызов | `()` |
| Разыменование | `*` `->` |
| Инкремент/декремент | `++` `--` |
| Ввод/вывод | `<<` `>>` |

**Нельзя перегрузить:** `.` `::` `?:` `sizeof` `typeid`

> [!warning] Правила хорошего тона
> - Перегружай операторы только когда это **интуитивно** (`Vector + Vector` — да, `User + User` — нет)
> - Если перегрузил `==`, перегрузи и `!=`
> - Если перегрузил `<`, перегрузи `>`, `<=`, `>=` (или используй `<=>` в C++20)
> - Составные операторы (`+=`) определяй как методы, бинарные (`+`) — через них как свободные функции
> - `operator=` всегда должен проверять самоприсваивание и возвращать `*this`

---

## Статические члены (`static`)

Статические члены принадлежат **классу**, а не конкретному объекту. Статическое поле существует в **единственном экземпляре** — одно на все объекты класса. Оно создаётся при запуске программы и живёт до её завершения, независимо от того, были ли созданы объекты класса.

### Статическое поле

```cpp
class User
{
public:
    User() { ++s_count; }
    ~User() { --s_count; }

    static int count() { return s_count; }  // Статический метод

private:
    static int s_count;  // Объявление
};

// Определение (обязательно, один раз в .cpp файле)
int User::s_count = 0;

// Использование:
User a, b, c;
qDebug() << User::count(); // 3 — вызываем через имя класса
```

### Статический метод

```cpp
class MathHelper
{
public:
    // Не нужен объект для вызова
    static double clamp(double value, double min, double max)
    {
        return qBound(min, value, max);
    }
};

// Вызов без создания объекта:
double result = MathHelper::clamp(15.0, 0.0, 10.0); // 10.0
```

> [!warning] Внимание
> Статический метод **не имеет** указателя `this`. Он не может обращаться к нестатическим полям и методам.

---

## `friend` — дружественные классы и функции

`friend` даёт внешнему коду доступ к `private` и `protected` членам.

```cpp
class Wallet
{
    friend class WalletInspector;  // WalletInspector имеет доступ к private

public:
    double balance() const { return m_balance; }

private:
    double m_balance = 0.0;
    QString m_secretKey = "abc123";
};

class WalletInspector
{
public:
    void inspect(const Wallet &w)
    {
        // Имеем доступ к private полям Wallet:
        qDebug() << "Secret key:" << w.m_secretKey;
    }
};
```

> [!tip] Совет
> Используй `friend` экономно. Если тебе нужен `friend` — подумай, может, лучше сделать публичный метод или пересмотреть архитектуру.

---

## `struct` vs `class`

В C++ `struct` и `class` — практически одно и то же. Единственное отличие:

| | `struct` | `class` |
|---|---------|---------|
| Доступ по умолчанию | `public` | `private` |
| Наследование по умолчанию | `public` | `private` |

```cpp
struct Point     // Всё public по умолчанию
{
    double x;
    double y;
};

class Point2     // Всё private по умолчанию
{
    double x;    // private
    double y;    // private
};
```

> [!tip] Совет
> Используй `struct` для простых структур данных (POD — Plain Old Data). Используй `class` для объектов с поведением и инвариантами.

---

## Итого

| Концепция | Назначение |
|-----------|-----------|
| `public` / `protected` / `private` | Контроль доступа к членам |
| Список инициализации | Эффективная инициализация полей |
| Конструктор по умолчанию | Создание объекта без аргументов |
| Копирующий конструктор | Глубокая копия объекта |
| Перемещающий конструктор | Быстрое «кража» данных из временного объекта |
| `explicit` | Запрет неявной конвертации в конструкторе |
| Правило пяти / нуля | Определи все 5 спец. методов — или ни одного |
| Перегрузка операторов | Интуитивный синтаксис для пользовательских типов |
| `static` | Общие данные/методы для всего класса |
| `friend` | Предоставление доступа к private (используй осторожно) |
| `struct` vs `class` | Отличие только в доступе по умолчанию |

---

> [!note] Навигация
> ← [[02-DataTypes|Типы данных]] | [[README|Оглавление]] | **Члены классов** | [[04-Inheritance|Наследование]] →
