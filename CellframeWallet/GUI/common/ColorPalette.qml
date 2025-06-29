pragma Singleton
import QtQuick 2.0

QtObject {
    id: colorPalette

    // Modern Dark Theme - Shared Color Palette
    // Общая цветовая палитра для вертикального и горизонтального режимов

    //=== ОСНОВНЫЕ ФОНЫ ===//
    readonly property color mainBackground: "#1A1D24"     // Комфортный темно-серый фон
    readonly property color secondaryBackground: "#242831"     // Вторичный фон
    readonly property color thirdBackground: "#2E3441"     // Третичный фон

    //=== ИНТЕРАКТИВНЫЕ ЭЛЕМЕНТЫ ===//
    readonly property color clickableObjects: "#E1E5E9"     // Светло-серый для кликабельных элементов
    readonly property color disabledClickableObjects: "#4A5568"     // Отключенные элементы
    readonly property color disablColor: "#6B7280"     // Цвет отключенных элементов
    readonly property color input: "#2D3748"     // Поля ввода
    readonly property color inputActive: "#4C51BF"     // Активные поля ввода
    readonly property color boxes: "#1A202C"     // Блоки/коробки
    readonly property color popup: "#1F2937"     // Всплывающие окна
    readonly property color grid: "#374151"     // Сетка
    readonly property color rowHover: "#374151"     // Наведение на строки
    readonly property color border: "#4B5563"     // Границы

    //=== СПЕЦИАЛЬНЫЕ ЭЛЕМЕНТЫ (только для горизонтального режима) ===//
    readonly property color tokenChangeButton: "#667EEA"     // Кнопки смены токенов
    readonly property color tokenChangeButtonHover: "#5A67D8"     // Наведение на кнопки токенов
    readonly property color progressBarActive: "#10B981"     // Активный прогресс-бар
    readonly property color loadingPanel: "#374151"     // Панель загрузки

    //=== ОСНОВНЫЕ КНОПКИ (ФИРМЕННЫЙ ГРАДИЕНТ) ===//
    readonly property color mainButtonColorNormal0: "#A361FF"     // Фирменный градиент начало
    readonly property color mainButtonColorNormal1: "#9580FF"     // Фирменный градиент конец
    readonly property color mainButtonColorHover0: "#7930DE"     // Фирменный наведение начало
    readonly property color mainButtonColorHover1: "#7F65FF"     // Фирменный наведение конец
    readonly property color secondaryButtonColor: "#373A42"     // Вторичные кнопки

    //=== ДОПОЛНИТЕЛЬНЫЕ ЦВЕТА (только для горизонтального режима) ===//
    readonly property color darkGreen: "#065F46"     // Темно-зеленый
    readonly property color lightGreen2: "#059669"     // Светло-зеленый 2
    readonly property color lightGray: "#9CA3AF"     // Светло-серый

    //=== БАЗОВАЯ ПАЛИТРА ===//
    readonly property color white: "#F9FAFB"     // Белый (чуть теплее)
    readonly property color gray: "#9CA3AF"     // Серый
    readonly property color grayDark: "#4B5563"     // Темно-серый
    readonly property color green: "#10B981"     // Зеленый (успех)
    readonly property color greenHover: "#059669"     // Зеленый наведение
    readonly property color orange: "#F59E0B"     // Оранжевый (предупреждение)
    readonly property color red: "#EF4444"     // Красный (ошибка)
    readonly property color redHover: "#DC2626"     // Красный наведение
    readonly property color darkYellow: "#F59E0B"     // Темно-желтый
    readonly property color lightGreen: "#34D399"     // Светло-зеленый
    readonly property color coral: "#06B6D4"     // Коралловый (циан)
    readonly property color neon: "#22D3EE"     // Неоновый
    readonly property color lime: "#84CC16"     // Лайм
    readonly property color buttonGray: "#6B7280"     // Серый для кнопок
    readonly property color crayola: "#38BDF8"     // Голубой
    readonly property color buttonLightGray: "#9CA3AF"     // Светло-серый для кнопок
    readonly property color yellowHistoryStatus: "#FBBF24"     // Желтый для статуса истории

    //=== ЦВЕТА ТЕКСТА (только для горизонтального режима) ===//
    readonly property color textColor: "#F9FAFB"     // Основной текст
    readonly property color textColorGray: "#D1D5DB"     // Серый текст
    readonly property color textColorGrayTwo: "#9CA3AF"     // Серый текст 2
    readonly property color textColorGrayThree: "#6B7280"     // Серый текст 3
    readonly property color placeHolderTextColor: "#9CA3AF"     // Placeholder текст
    readonly property color textColorYellow: "#FBBF24"     // Желтый текст
    readonly property color textColorLightBlue: "#22D3EE"     // Светло-голубой текст
    readonly property color textColorLightGreen: "#34D399"     // Светло-зеленый текст
    readonly property color textColorGreen: "#10B981"     // Зеленый текст
    readonly property color textColorRed: "#EF4444"     // Красный текст
    readonly property color textColorGreenHovered: "#059669"     // Зеленый текст наведение
    readonly property color textColorRedHovered: "#DC2626"     // Красный текст наведение

    //=== ПАРАМЕТРЫ ===//
    readonly property real frameRadius: 16            // Радиус рамок (увеличен для современности)
    readonly property real popupRadius: 20            // Радиус всплывающих окон
    readonly property real radiusButton: 12            // Радиус кнопок

    //=== ТЕНИ ===//
    readonly property color shadowColor: "#000000"     // Цвет теней
    readonly property color reflection: "#374151"     // Отражение
    readonly property color reflectionLight: "#4B5563"     // Светлое отражение
    readonly property color networkPanelShadow: "#00000080"   // Тень сетевой панели
    readonly property real radiusShadow: 12.0          // Радиус тени
    readonly property real radiusShadowSmall: 6.0           // Малый радиус тени
    readonly property real hOffset: 4             // Горизонтальное смещение тени
    readonly property real vOffset: 4             // Вертикальное смещение тени
    readonly property color buttonInnerShadow: "#8B5CF6"     // Внутренняя тень кнопки
    readonly property color buttonShadow: "#1F2937"     // Тень кнопки

    //=== ДЕТАЛИЗИРОВАННЫЕ ТЕНИ ===//
    //---shadowMain---//
    readonly property color shadowMain: "#000000"
    readonly property real shadowMainVOffset: 8
    readonly property real shadowMainHOffset: 0
    readonly property real shadowMainRadius: 16
    readonly property real shadowMainOpacity: 0.25
    //---navActiveLinkShadow---//
    readonly property color navActiveLinkShadow: "#A361FF"
    readonly property real navActiveLinkShadowVOffset: 2
    readonly property real navActiveLinkShadowHOffset: 0
    readonly property real navActiveLinkShadowRadius: 8
    readonly property real navActiveLinkShadowOpacity: 0.3
    //---mainButtonShadow---//
    readonly property color mainButtonShadow: "#000000"
    readonly property real mainButtonShadowVOffset: 4
    readonly property real mainButtonShadowHOffset: 0
    readonly property real mainButtonShadowRadius: 12
    readonly property real mainButtonShadowOpacity: 0.3
    //---innerShadow---//
    readonly property color innerShadow: "#000000"
    readonly property real innerShadowVOffset: 2
    readonly property real innerShadowHOffset: 0
    readonly property real innerShadowRadius: 8
    readonly property real innerShadowOpacity: 0.2
    //---blockInnerShadow---//
    readonly property color blockInnerShadow: "#000000"
    readonly property real blockInnerShadowVOffset: 4
    readonly property real blockInnerShadowHOffset: 0
    readonly property real blockInnerShadowRadius: 12
    readonly property real blockInnerShadowOpacity: 0.15
    //---buttonsShadowDrop---//
    readonly property color buttonsShadowDrop: "#000000"
    readonly property real buttonsShadowDropVOffset: 4
    readonly property real buttonsShadowDropHOffset: 0
    readonly property real buttonsShadowDropRadius: 12
    readonly property real buttonsShadowDropOpacity: 0.3
    //---buttonsShadowInner---//
    readonly property color buttonsShadowInner: "#8B5CF6"
    readonly property real buttonsShadowInnerVOffset: 1
    readonly property real buttonsShadowInnerHOffset: 0
    readonly property real buttonsShadowInnerRadius: 4
    readonly property real buttonsShadowInnerOpacity: 0.8
    //---MainBlockShadowDrop---//
    readonly property color mainBlockShadowDrop: "#A361FF"
    readonly property real mainBlockShadowDropVOffset: 2
    readonly property real mainBlockShadowDropHOffset: 0
    readonly property real mainBlockShadowDropRadius: 8
    readonly property real mainBlockShadowDropOpacity: 0.2
    //---MainBlockShadowInner---//
    readonly property color mainBlockShadowInner: "#000000"
    readonly property real mainBlockShadowInnerVOffset: 2
    readonly property real mainBlockShadowInnerHOffset: 0
    readonly property real mainBlockShadowInnerRadius: 6
    readonly property real mainBlockShadowInnerOpacity: 0.1
    //---modalShadow---//
    readonly property color modalShadow: "#000000"
    readonly property real modalShadowVOffset: 12
    readonly property real modalShadowHOffset: 0
    readonly property real modalShadowRadius: 24
    readonly property real modalShadowOpacity: 0.4
    //---notClickableObject---//
    readonly property color notClickableObject: "#000000"
    readonly property real notClickableObjectVOffset: 4
    readonly property real notClickableObjectHOffset: 0
    readonly property real notClickableObjectRadius: 8
    readonly property real notClickableObjectOpacity: 0.15
    //---comboBoxShadow---//
    readonly property color comboBoxShadow: "#000000"
    readonly property real comboBoxShadowVOffset: 6
    readonly property real comboBoxShadowHOffset: 0
    readonly property real comboBoxShadowRadius: 12
    readonly property real comboBoxShadowOpacity: 0.25
}
