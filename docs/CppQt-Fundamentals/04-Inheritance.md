# Наследование классов

> [!note] Навигация
> ← [[03-ClassMembers|Члены классов]] | [[README|Оглавление]] | **Наследование** | [[05-SOLID-KISS-DRY|SOLID, KISS, DRY]] →

---

## Зачем нужно наследование

Наследование — один из ключевых механизмов ООП. Оно позволяет создать новый класс на основе существующего. Новый класс (наследник, derived) **получает все поля и методы** базового класса (base) и может добавить свои или изменить поведение.

Это экономит код (не нужно дублировать общий функционал) и даёт возможность **полиморфизма** — обрабатывать объекты разных типов через единый интерфейс. В Qt наследование используется повсеместно: все виджеты наследуют `QWidget`, все модели — `QAbstractItemModel`, и так далее.

```cpp
class Shape           // Базовый класс
{
public:
    void setColor(const QString &color) { m_color = color; }
    QString color() const { return m_color; }

private:
    QString m_color;
};

class Circle : public Shape   // Circle наследует Shape
{
public:
    void setRadius(double r) { m_radius = r; }
    double radius() const { return m_radius; }

private:
    double m_radius = 0;
};

// Circle имеет и setColor(), и setRadius():
Circle c;
c.setColor("red");
c.setRadius(5.0);
```

---

## Виды наследования

```cpp
class Derived : public Base    { };  // Всё остаётся как есть
class Derived : protected Base { };  // public → protected
class Derived : private Base   { };  // Всё → private
```

| Наследование | `public` члены базы | `protected` члены базы | `private` члены базы |
|-------------|--------------------|-----------------------|---------------------|
| `public` | `public` | `protected` | недоступны |
| `protected` | `protected` | `protected` | недоступны |
| `private` | `private` | `private` | недоступны |

> [!tip] Совет
> В 99% случаев используй `public` наследование. В Qt всегда `public`:
> ```cpp
> class MyWidget : public QWidget { };
> ```

---

## Виртуальные функции

Виртуальные функции — ключ к **полиморфизму**. Полиморфизм (от греч. «много форм») — это возможность вызывать одну и ту же функцию, но получать **разное поведение** в зависимости от реального типа объекта. Виртуальные функции позволяют наследнику **переопределить** поведение базового класса, и при вызове через указатель или ссылку на базовый тип будет вызвана правильная версия.

Это фундаментальный механизм, без которого невозможно написать расширяемый код. Разберём подробно, как это работает.

### Без `virtual` — какая функция вызовется?

```cpp
class Base
{
public:
    void greet() { qDebug() << "Hello from Base"; }
};

class Derived : public Base
{
public:
    void greet() { qDebug() << "Hello from Derived"; }
};

Derived d;
Base *ptr = &d;     // Указатель базового типа на объект Derived

ptr->greet();       // "Hello from Base" — вызвалась версия Base!
d.greet();          // "Hello from Derived"
```

Без `virtual` компилятор смотрит на **тип указателя**, а не на реальный тип объекта.

### С `virtual` — полиморфизм

```cpp
class Base
{
public:
    virtual void greet() { qDebug() << "Hello from Base"; }
};

class Derived : public Base
{
public:
    void greet() override { qDebug() << "Hello from Derived"; }
};

Derived d;
Base *ptr = &d;

ptr->greet();       // "Hello from Derived" — вызвалась версия Derived!
d.greet();          // "Hello from Derived"
```

С `virtual` компилятор смотрит на **реальный тип объекта** (через vtable).

> [!warning] Внимание
> Всегда помечай переопределённые функции ключевым словом `override`. Это помогает компилятору обнаруживать ошибки:
> ```cpp
> class Derived : public Base
> {
>     void greet() override;  // OK — Base имеет virtual greet()
>     void gret() override;   // ОШИБКА КОМПИЛЯЦИИ — опечатка поймана!
> };
> ```

---

## Таблица виртуальных функций (vtable)

Как компилятор «знает», какую функцию вызвать? Через **vtable** (virtual table) — скрытую таблицу указателей на функции, которую компилятор создаёт для каждого класса с виртуальными функциями. Понимание vtable не обязательно для написания кода, но помогает понять, что происходит «под капотом» и почему виртуальные вызовы чуть медленнее обычных.

```
Объект Derived в памяти:
┌──────────────┐
│ vptr ────────────→ vtable Derived:
│              │     ┌─────────────────┐
│ поля Base    │     │ greet → Derived::greet
│              │     │ speak → Base::speak (не переопределён)
│ поля Derived │     └─────────────────┘
└──────────────┘
```

Каждый объект с виртуальными функциями содержит скрытый указатель **vptr** на vtable своего класса. При вызове `ptr->greet()` программа:
1. Берёт `vptr` из объекта
2. Находит в vtable адрес `greet()`
3. Вызывает нужную версию

> [!note] Цена виртуальности
> Виртуальные функции добавляют небольшой overhead:
> - **+8 байт** на каждый объект (один `vptr` — указатель на 64-битной системе)
> - **Одна косвенная адресация** при каждом вызове (вместо прямого перехода по адресу функции — сначала читаем адрес из vtable, потом переходим). Это порядка **2-5 нс** дополнительно
> - Виртуальные функции **не могут быть заинлайнены** компилятором (потому что конкретная функция неизвестна на этапе компиляции)
>
> На практике в Qt это несущественно — все QObject уже виртуальные, и 8 байт на фоне размера QObject (~16-32 байта базовых данных) — капля в море.

---

## Чисто виртуальные функции и абстрактные классы

**Чисто виртуальная функция** — функция без реализации (помечена `= 0`). Класс с хотя бы одной такой функцией — **абстрактный**: от него нельзя создать объект. Абстрактный класс — это по сути **интерфейс** (контракт), который говорит «все наследники обязаны реализовать эти методы». Если наследник не реализует все чисто виртуальные функции — он тоже абстрактный.

```cpp
class Shape
{
public:
    virtual double area() const = 0;   // = 0 → чисто виртуальная
    virtual QString name() const = 0;

    virtual ~Shape() = default;
};

// Shape s;  // ОШИБКА — нельзя создать объект абстрактного класса

class Circle : public Shape
{
public:
    Circle(double r) : m_radius(r) {}

    double area() const override
    {
        return 3.14159 * m_radius * m_radius;
    }

    QString name() const override { return "Circle"; }

private:
    double m_radius;
};

class Rectangle : public Shape
{
public:
    Rectangle(double w, double h) : m_width(w), m_height(h) {}

    double area() const override { return m_width * m_height; }
    QString name() const override { return "Rectangle"; }

private:
    double m_width, m_height;
};

// Полиморфизм в действии:
QList<Shape*> shapes;
shapes.append(new Circle(5));
shapes.append(new Rectangle(3, 4));

for(Shape *s : shapes)
{
    qDebug() << s->name() << "area:" << s->area();
}
// "Circle area: 78.5398"
// "Rectangle area: 12"
```

---

## Виртуальный деструктор

> [!warning] Критически важно
> Если класс предназначен для наследования и может удаляться через указатель на базовый тип — **деструктор должен быть виртуальным**.

```cpp
class Base
{
public:
    ~Base() { qDebug() << "~Base"; }  // НЕ виртуальный!
};

class Derived : public Base
{
public:
    ~Derived() { qDebug() << "~Derived"; delete[] m_data; }
private:
    char *m_data = new char[1000];
};

Base *ptr = new Derived();
delete ptr;
// Вывод: "~Base"
// ~Derived НЕ вызвался → утечка 1000 байт!
```

**Исправление:**

```cpp
class Base
{
public:
    virtual ~Base() { qDebug() << "~Base"; }  // Виртуальный!
};

// Теперь:
Base *ptr = new Derived();
delete ptr;
// Вывод: "~Derived" затем "~Base" — всё правильно
```

---

## Множественное наследование

Класс может наследовать **несколько** базовых классов:

```cpp
class Printable
{
public:
    virtual void print() const = 0;
};

class Serializable
{
public:
    virtual QByteArray serialize() const = 0;
};

class Document : public Printable, public Serializable
{
public:
    void print() const override { qDebug() << "Printing..."; }
    QByteArray serialize() const override { return "{}"; }
};
```

### Diamond problem (проблема ромба)

```
      Animal
      /    \
   Dog      Pet
      \    /
     PetDog     ← Animal дублируется!
```

```cpp
class Animal
{
public:
    QString m_name;
};

class Dog : public Animal { };
class Pet : public Animal { };

class PetDog : public Dog, public Pet
{
    void test()
    {
        // m_name;  // ОШИБКА — неоднозначность: Dog::m_name или Pet::m_name?
        Dog::m_name = "Rex";  // Надо уточнять
    }
};
```

### Виртуальное наследование — решение проблемы ромба

```cpp
class Animal
{
public:
    QString m_name;
};

class Dog : virtual public Animal { };  // virtual!
class Pet : virtual public Animal { };  // virtual!

class PetDog : public Dog, public Pet
{
    void test()
    {
        m_name = "Rex";  // OK — Animal только один
    }
};
```

> [!tip] Совет
> Множественное наследование используется нечасто. Предпочитай **интерфейсы** (абстрактные классы с чисто виртуальными функциями) — это безопаснее. В Qt множественное наследование QObject запрещено — QObject должен быть **первым** и **единственным** QObject в списке наследования.

---

## Кастование (приведение типов) в иерархии

Кастование нужно, когда ты работаешь с указателем на базовый тип, но знаешь (или предполагаешь), что реальный объект — определённый наследник, и хочешь получить доступ к его специфичным методам.

### `static_cast` — без проверки во время выполнения

Самый быстрый каст — компилятор просто «верит тебе на слово». Никакой проверки в runtime. Если ты ошибся — **undefined behavior** (программа может упасть, а может работать неправильно без видимых ошибок — что ещё хуже).

```cpp
Base *base = new Derived();
Derived *d = static_cast<Derived*>(base);  // Быстро — 0 нс overhead
// Если base НЕ указывает на Derived — undefined behavior (краш или повреждение памяти)
```

### `dynamic_cast` — с проверкой (нужен хотя бы один virtual метод)

Безопасный каст — проверяет реальный тип объекта в runtime через RTTI (Run-Time Type Information). Если каст невозможен — возвращает `nullptr` (для указателей) или бросает исключение (для ссылок). Медленнее `static_cast` из-за проверки (порядка **50-100 нс**), но **безопасен**.

```cpp
Base *base = getObject();  // Может быть любой наследник
Derived *d = dynamic_cast<Derived*>(base);
if(d)
{
    // base действительно указывал на Derived
    d->derivedMethod();
}
else
{
    // base указывал на другой тип — каст не удался, d == nullptr
}
```

### `qobject_cast` — Qt аналог dynamic_cast

```cpp
QWidget *widget = getWidget();
QPushButton *btn = qobject_cast<QPushButton*>(widget);
if(btn)
{
    btn->setText("Found it!");
}
```

> [!tip] Совет
> Для QObject-наследников всегда используй `qobject_cast` — он быстрее `dynamic_cast` и не требует RTTI.

### Сравнение кастов

| Каст | Проверка | Скорость | Когда использовать |
|------|----------|----------|-------------------|
| `static_cast` | Нет | Быстро | Когда уверен в типе |
| `dynamic_cast` | Да (runtime) | Медленнее | Когда не уверен |
| `qobject_cast` | Да (мета-система) | Быстро | Для QObject-наследников |
| C-style `(Type*)` | Нет | Быстро | Никогда (опасно) |

---

## Практический пример: какая функция вызовется?

```cpp
class A
{
public:
    virtual void foo() { qDebug() << "A::foo"; }
    void bar()         { qDebug() << "A::bar"; }
};

class B : public A
{
public:
    void foo() override { qDebug() << "B::foo"; }
    void bar()          { qDebug() << "B::bar"; }
};

class C : public B
{
public:
    void foo() override { qDebug() << "C::foo"; }
};

C obj;
A *ptrA = &obj;
B *ptrB = &obj;

ptrA->foo();  // "C::foo"  — virtual, смотрим реальный тип (C)
ptrA->bar();  // "A::bar"  — НЕ virtual, смотрим тип указателя (A)
ptrB->foo();  // "C::foo"  — virtual, смотрим реальный тип (C)
ptrB->bar();  // "B::bar"  — НЕ virtual, смотрим тип указателя (B)
obj.foo();    // "C::foo"  — прямой вызов на объекте C
obj.bar();    // "B::bar"  — B::bar скрывает A::bar для типа C/B
```

> [!warning] Внимание
> `bar()` не виртуальная — поэтому вызывается версия того класса, на который указывает **тип указателя**. `foo()` виртуальная — вызывается версия **реального объекта** (C).

---

## Итого

| Концепция | Назначение |
|-----------|-----------|
| `virtual` | Позволяет наследнику переопределить поведение |
| `override` | Явно помечает переопределение (ловит опечатки) |
| `= 0` | Чисто виртуальная → абстрактный класс |
| Виртуальный деструктор | Обязателен для базовых классов с наследниками |
| Виртуальное наследование | Решение diamond problem |
| `qobject_cast` | Безопасный каст для QObject |

---

> [!note] Навигация
> ← [[03-ClassMembers|Члены классов]] | [[README|Оглавление]] | **Наследование** | [[05-SOLID-KISS-DRY|SOLID, KISS, DRY]] →
