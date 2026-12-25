# Справочник товаров

> **Лабораторная работа по дисциплине «Рефакторинг программного обеспечения»**

## Описание проекта

Flutter-приложение загружает каталог из DummyJSON. Товары можно искать, фильтровать по категории, сортировать и сохранять в избранном. У каждого товара есть экран с подробностями.

**Цель работы** — восстановить исходную архитектуру, выявить запахи кода и проверить поведение приложения до и после рефакторинга.

## Диаграммы классов

### Было

Диаграмма показывает все восемь классов приложения из `lib/` на первом коммите `5684600` и основные связи между ними.

```mermaid
classDiagram
    direction TB
    class ProductApp
    class ProductListScreen
    class ProductListScreenState["_ProductListScreenState"]
    class ProductDetailScreen
    class ProductState
    class ProductRepository
    class ProductApiClient
    class Product

    ProductApp ..> ProductListScreen
    ProductListScreen ..> ProductListScreenState
    ProductListScreenState *-- ProductState
    ProductListScreenState ..> ProductDetailScreen
    ProductListScreenState ..> Product
    ProductDetailScreen --> ProductState
    ProductDetailScreen --> Product
    ProductState --> ProductRepository
    ProductState --> Product
    ProductRepository --> ProductApiClient
    ProductRepository ..> Product
```

`main()` запускает `ProductApp`. Список товаров и экран подробностей используют общий `ProductState`. Репозиторий запрашивает каталог и категории через API-клиент и преобразует данные о товарах в объекты `Product`. Состояние управляет поиском, фильтрами и сортировкой, а также сохраняет избранное через `SharedPreferences`.

[Исходники диаграммы](https://github.com/wepopbottles/lab6_spravochnik/tree/56846007cbaf0f7e6ac2e60699dab9cac9a76084/lib)

### Стало

Диаграмма показывает девять классов приложения, перечисление `ProductSort` и модули загрузки каталога, отбора товаров и форматирования цены из `lib/` на коммите `795726c` ветки `final/refactored`.

```mermaid
classDiagram
    direction TB
    class ProductApp
    class ProductListScreen
    class ProductListScreenState["_ProductListScreenState"]
    class ProductDetailScreen
    class ProductState {
        +loadData()
    }
    class CatalogLoading["catalog_loading.dart"] {
        +loadCatalog()
    }
    class ProductRepository
    class ProductApiClient
    class Product
    class FavoritesStorage
    class ProductSelection["product_selection.dart"] {
        +selectProducts()
    }
    class ProductSort {
        <<enumeration>>
    }
    class PriceFormat["price_format.dart"] {
        +formatPrice()
    }

    ProductApp ..> ProductListScreen
    ProductListScreen ..> ProductListScreenState
    ProductListScreenState *-- ProductState
    ProductListScreenState ..> ProductDetailScreen
    ProductDetailScreen --> ProductState
    ProductDetailScreen --> Product
    ProductListScreenState ..> PriceFormat
    ProductDetailScreen ..> PriceFormat
    ProductState --> Product
    ProductState --> ProductSort
    ProductState ..> ProductSelection : делегирует отбор
    ProductSelection ..> ProductSort
    ProductState *-- FavoritesStorage
    ProductState ..> CatalogLoading : делегирует загрузку
    CatalogLoading ..> ProductRepository : товары и категории
    ProductRepository --> ProductApiClient
    ProductRepository ..> Product
```

`ProductState` хранит списки каталога и избранного с доступом для чтения, использует `ProductSort` и делегирует запись избранного в `FavoritesStorage`. `ProductState.loadData()` вызывает `loadCatalog()` из `catalog_loading.dart`. Функция последовательно запрашивает товары и категории через `ProductRepository` и возвращает оба списка вместе. `ProductState` публикует их только после успешной загрузки. При сбое прежний каталог сохраняется, а после успешного обновления фильтр сбрасывается, если выбранная категория исчезла. `ProductState.filteredProducts` передаёт каталог и параметры в `selectProducts()`, которая фильтрует и сортирует отдельный список. Оба экрана форматируют цену через `formatPrice()`. Экран подробностей собирает изображение, сведения и кнопку избранного в отдельных методах.

[Исходники итоговой системы](https://github.com/wepopbottles/lab6_spravochnik/tree/795726ccd78b9d9a6a7ebcbdf547542c9df8c98c/lib)

## Запахи кода в исходной версии

Каждая строка соответствует одному будущему Issue. Проявления одного запаха можно разобрать в отдельных блоках внутри Issue.

| № | Запах | Где проявляется и что можно изменить |
| --- | --- | --- |
| 1 | Одержимость элементарными типами | В `ProductState` и меню `ProductListScreen` подписи четырёх вариантов сортировки служат идентификаторами режимов. Ввести `ProductSort`, оставив подписи в интерфейсе. Значение `«Все»` одновременно служит подписью фильтра и специальным значением категории. Выразить отсутствие фильтра отдельно. |
| 2 | Нарушение инкапсуляции | Публичные поля и изменяемые списки `products`, `categories` и `favorites` в `ProductState` можно менять в обход методов и уведомлений. Ограничить запись методами состояния и предоставить доступ для чтения. |
| 3 | Повторяющийся код | В `ProductApiClient` оба запроса повторяют GET с тайм-аутом. Карточка в списке и экран подробностей дублируют формат цены. Выделить общие операции в каждом из этих двух мест. |
| 4 | Смешение обязанностей | `ProductState` управляет каталогом и напрямую читает и записывает идентификаторы избранного через `SharedPreferences`. Вынести хранение, сохранив ключ `favorites` и список строковых идентификаторов. |
| 5 | Длинный метод | `ProductDetailScreen.build()` собирает изображение, сведения о товаре и кнопку избранного внутри одного дерева виджетов. Выделить именованные методы для частей экрана. |

В первом коммите есть отдельный дефект загрузки. При сбое запроса категорий `ProductState.loadData()` успевает заменить товары и оставляет прежние категории. В истории `main` уже есть [исправление частичного обновления](https://github.com/wepopbottles/lab6_spravochnik/commit/8545830ca24a2503408c7e65a8387ea52e241bae) и [типизация сортировки из предыдущего цикла](https://github.com/wepopbottles/lab6_spravochnik/commit/f0e7c963b17887e6f8611699ea806f0840039f12).

## Инструкция по запуску

Нужен Flutter SDK с Dart 3.10 или совместимой версией Dart 3, устройство или эмулятор и доступ к DummyJSON.

```bash
flutter pub get
flutter run
```

### Проверка

```bash
flutter test
flutter analyze
```
