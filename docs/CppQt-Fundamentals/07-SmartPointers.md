# Умные указатели (Smart Pointers)

> [!note] Навигация
> ← [[06-Containers|Контейнеры]] | [[README|Оглавление]] | **Умные указатели** | [[08-Lambdas|Лямбды]] →

---

## Зачем нужны умные указатели

Обычные (сырые) указатели — источник проблем:

```cpp
void problematic()
{
    Widget *w = new Widget();
    // ... куча кода ...
    if(error)
        return;     // Утечка! delete не вызван
    // ... ещё код ...
    delete w;
}
```

Умный указатель — это объект-обёртка, который **автоматически** вызывает `delete`, когда указатель больше не нужен. Это RAII в действии (см. [[01-Memory|Память]]).

Идея простая: вместо сырого указателя (`Widget *w`) используешь объект-обёртку (`std::unique_ptr<Widget> w`), который живёт на стеке. Когда обёртка выходит из области видимости — её деструктор автоматически вызывает `delete` для управляемого объекта. Никаких утечек, никаких забытых `delete`, даже при ранних `return` и исключениях.

---

## STL умные указатели

### `std::unique_ptr` — единоличный владелец

Только **один** `unique_ptr` может владеть объектом. Когда `unique_ptr` уничтожается — объект удаляется.

```cpp
#include <memory>

void example()
{
    // Создание
    std::unique_ptr<Widget> w = std::make_unique<Widget>();
    w->show();

    // unique_ptr нельзя копировать:
    // std::unique_ptr<Widget> w2 = w;  // ОШИБКА КОМПИЛЯЦИИ

    // Но можно перемещать (передавать владение):
    std::unique_ptr<Widget> w2 = std::move(w);
    // Теперь w == nullptr, w2 владеет объектом

}   // w2 уничтожается → Widget автоматически удаляется
```

**Когда использовать:** когда у объекта **один владелец**. Это самый частый и самый лёгкий умный указатель. Его overhead — **ровно ноль** по сравнению с сырым указателем: тот же размер (8 байт на 64-бит), тот же сгенерированный машинный код. Компилятор полностью оптимизирует обёртку. Это должен быть твой **умный указатель по умолчанию** — используй его, если нет явной причины использовать `shared_ptr`.

---

### `std::shared_ptr` — разделяемое владение

Несколько `shared_ptr` могут указывать на один объект. Объект удаляется, когда **последний** `shared_ptr` уничтожен.

```cpp
#include <memory>

void example()
{
    std::shared_ptr<Widget> a = std::make_shared<Widget>();
    {
        std::shared_ptr<Widget> b = a;  // Копирование — OK
        std::shared_ptr<Widget> c = a;  // Ещё одна копия
        // Счётчик ссылок (ref count) = 3

        qDebug() << a.use_count(); // 3
    }
    // b и c уничтожены, ref count = 1
    // Widget ещё жив — a владеет им
}
// a уничтожен, ref count = 0 → Widget удаляется
```

**Внутри shared_ptr:**

```
shared_ptr a ──┐
shared_ptr b ──┼──→ [ref_count=3] [Widget объект]
shared_ptr c ──┘
```

**Когда использовать:** когда объектом владеют **несколько** частей программы, и неизвестно, кто освободит последним.

> [!warning] Цена shared_ptr
> `shared_ptr` значительно дороже `unique_ptr`:
> - **+16 байт** на объект: указатель (8 байт) + указатель на control block (8 байт)
> - Control block содержит два атомарных счётчика: strong ref count и weak ref count
> - Каждое копирование/уничтожение `shared_ptr` — **атомарная операция** (atomic increment/decrement), которая стоит **~10-20 нс** (в многопоточной среде — больше из-за синхронизации кэшей между ядрами)
> - Дополнительное выделение памяти под control block (если не используешь `make_shared`)
>
> Не используй его по умолчанию — только когда действительно нужно разделяемое владение.

---

### `std::weak_ptr` — наблюдатель без владения

`weak_ptr` указывает на объект, управляемый `shared_ptr`, но **не увеличивает** счётчик ссылок. Объект может быть удалён, пока `weak_ptr` на него ссылается.

```cpp
std::shared_ptr<Widget> shared = std::make_shared<Widget>();
std::weak_ptr<Widget> weak = shared;  // НЕ увеличивает ref count

// Чтобы использовать weak_ptr, нужно «заблокировать» его:
if(auto locked = weak.lock())  // Возвращает shared_ptr или nullptr
{
    locked->show();  // Объект жив — используем
}
else
{
    // Объект уже удалён
}

// Другой способ проверки:
if(!weak.expired())
{
    auto locked = weak.lock();
    // ...
}
```

**Зачем нужен:**
1. **Разрыв циклических ссылок** — если A держит `shared_ptr` на B, а B держит `shared_ptr` на A, ни один из них никогда не удалится (ref count никогда не станет 0). Замени одну из ссылок на `weak_ptr` — цикл разорван
2. **Кэши** — хранишь `weak_ptr`, объект удаляется, если больше никому не нужен. Перед использованием делаешь `lock()` — если объект жив, получаешь `shared_ptr`, если нет — nullptr
3. **Передача в лямбды** — об этом подробнее ниже

---

## Qt умные указатели

### `QScopedPointer` — аналог `std::unique_ptr`

```cpp
void example()
{
    QScopedPointer<Widget> w(new Widget());
    w->show();

    // Нельзя копировать и перемещать
}   // Widget автоматически удаляется
```

> [!tip] Совет
> В новом коде предпочитай `std::unique_ptr` — он стандартный, поддерживает `std::move` и более гибкий. `QScopedPointer` — это наследие до C++11.

---

### `QSharedPointer` — аналог `std::shared_ptr`

```cpp
QSharedPointer<Widget> a = QSharedPointer<Widget>::create();
QSharedPointer<Widget> b = a;  // Разделяемое владение

qDebug() << !a.isNull();  // true
```

---

### `QWeakPointer` — аналог `std::weak_ptr`

```cpp
QSharedPointer<Widget> shared = QSharedPointer<Widget>::create();
QWeakPointer<Widget> weak = shared;

if(auto locked = weak.toStrongRef())
{
    locked->show();  // Объект жив
}
```

---

### `QPointer` — специальный Qt указатель для QObject

`QPointer` — уникальный Qt указатель, работает **только** с наследниками `QObject`. Автоматически обнуляется, когда объект удаляется.

```cpp
QPointer<QWidget> ptr = new QWidget();

qDebug() << ptr.isNull();  // false

delete ptr.data();          // Или объект удалён родителем

qDebug() << ptr.isNull();  // true — автоматически обнулился!
```

> [!tip] Совет
> `QPointer` идеален для хранения указателей на QObject-виджеты, которые могут быть удалены parent-child системой в любой момент. Это **не** владеющий указатель — он просто отслеживает, жив ли объект.

---

## Сравнение умных указателей

| Указатель | Владение | Копирование | Аналог |
|-----------|----------|-------------|--------|
| `std::unique_ptr` | Единоличное | Нет (только move) | `QScopedPointer` |
| `std::shared_ptr` | Разделяемое | Да | `QSharedPointer` |
| `std::weak_ptr` | Нет (наблюдатель) | Да | `QWeakPointer` |
| `QPointer` | Нет (наблюдатель) | Да | — (уникален для Qt) |

---

## Зачем передавать weak pointer в лямбду

Это одна из самых важных практик в Qt-разработке. Рассмотрим проблему:

### Проблема: dangling pointer в лямбде

```cpp
class MyController : public QObject
{
public:
    void startAsync()
    {
        // Захватываем this в лямбду
        QTimer::singleShot(5000, [this]()
        {
            // Через 5 секунд — а жив ли ещё this?
            this->processResult();  // КРАШ, если объект удалён!
        });
    }
};

// Сценарий:
MyController *ctrl = new MyController();
ctrl->startAsync();   // Запускаем таймер на 5 секунд
delete ctrl;          // Удаляем через 1 секунду
// Через 4 секунды лямбда вызовется → обратится к удалённому объекту → КРАШ
```

### Решение: QPointer

```cpp
void startAsync()
{
    QPointer<MyController> self = this;
    QTimer::singleShot(5000, [self]()
    {
        if(!self)
            return;  // Объект уже удалён — выходим безопасно
        self->processResult();
    });
}
```

### Решение: std::weak_ptr

```cpp
class MyService : public std::enable_shared_from_this<MyService>
{
public:
    void startAsync()
    {
        std::weak_ptr<MyService> weak = shared_from_this();
        QTimer::singleShot(5000, [weak]()
        {
            if(auto self = weak.lock())
            {
                self->processResult();  // Объект жив — работаем
            }
            // Если lock() вернул nullptr — объект удалён, ничего не делаем
        });
    }
};
```

### Решение: QWeakPointer

```cpp
void startAsync(QSharedPointer<MyService> service)
{
    QWeakPointer<MyService> weak = service;
    QTimer::singleShot(5000, [weak]()
    {
        if(auto strong = weak.toStrongRef())
        {
            strong->processResult();
        }
    });
}
```

> [!warning] Почему нельзя захватывать this напрямую
> Лямбда может пережить объект, который создал её. Это особенно часто бывает с:
> - `QTimer::singleShot`
> - Асинхронными сетевыми запросами
> - `QMetaObject::invokeMethod` с `Qt::QueuedConnection`
> - `QtConcurrent::run`
>
> Всегда передавай **weak pointer** в такие лямбды, чтобы безопасно проверить, жив ли объект.

> [!tip] Практическое правило
> - Лямбда живёт **столько же** или **меньше**, чем объект → можно захватить `this`
> - Лямбда может **пережить** объект → используй `QPointer` или `weak_ptr`
> - Подключение через `connect(sender, signal, receiver, lambda)` с указанием `receiver` → Qt автоматически отключит при удалении receiver

---

## Когда что использовать — итого

| Ситуация | Указатель |
|----------|-----------|
| Один владелец, простой случай | `std::unique_ptr` |
| Разделяемое владение | `std::shared_ptr` |
| Наблюдатель за shared_ptr | `std::weak_ptr` |
| Указатель на QObject, может быть удалён | `QPointer` |
| Лямбда может пережить объект | `QPointer` или `std::weak_ptr` |
| QObject с родителем | Сырой указатель + parent (Qt управляет) |

---

> [!note] Навигация
> ← [[06-Containers|Контейнеры]] | [[README|Оглавление]] | **Умные указатели** | [[08-Lambdas|Лямбды]] →
