# Обоснование ограничений

## Enum-типы

| Тип | Значения | BR |
|---|---|---|
| `restaurant_status` | `'активен'`, `'неактивен'` | BR-4.3 |
| `product_status` | `'доступно'`, `'нет_в_наличии'`, `'архив'` | BR-5.5 |
| `courier_status` | `'свободен'`, `'занят'`, `'на_доставке'`, `'уволен'` | BR-6.2 |
| `order_status` | `'создан'`, `'готовится'`, `'в_доставке'`, `'доставлен'`, `'отменён'` | BR-7.7 |
| `order_pay_status` | `'ожидает'`, `'оплачен'`, `'ошибка'` | BR-7.9 |
| `payment_status` | `'успех'`, `'ошибка'`, `'в_обработке'` | BR-8.2 |
| `payment_type` | `'карта'`, `'наличные'`, `'безнал'` | BR-8.2 |
| `review_entity_type` | `'блюдо'`, `'ресторан'`, `'заказ'` | BR-9.1 |

---

## Ловушки

### Ловушка 1: `payment` — неполная сущность

**Какие атрибуты добавил в `payment` и почему** (BR-8.2):

```
payment_type          – тип оплаты попытки (BR-8.2)
amount                – сумма попытки, равна order.total_amount (BR-8.4)
transaction_ref       – идентификатор транзакции от провайдера, уникален (BR-8.3);
                        назван без суффикса _id, потому что это строка, а не UUID (BR-11.1)
transaction_timestamp – дата и время транзакции (BR-8.2)
status                – статус попытки (BR-8.2)
Данные карт не хранятся (BR-8.5).
```

**Где хранится тип оплаты — `payment` или `order`** (BR-8.6):

```
В payment: тип относится к конкретной попытке, у разных попыток одного заказа он может отличаться.
В order хранится только общий pay_status (BR-7.8), его обновляет триггер payment_pay_status_change (BR-8.7).
```

### Ловушка 2: `order.address_id` — принадлежность клиенту (BR-7.4)

**Как обеспечено, что адрес доставки принадлежит клиенту:**

```
Составной FK на таблицу связей:

foreign key (client_id, address_id) references client_address (client_id, address_id)

Заказ нельзя оформить на адрес, который не привязан к этому клиенту.
```

### Ловушка 3: `order_structure` — один ресторан в заказе (BR-7.3)

**Как обеспечено, что все блюда из `order.restaurant_id`:**

```
Триггер order_structure_check на order_structure: ресторан блюда должен совпадать с рестораном заказа.
Триггеры order_restaurant_change_check и product_restaurant_change_check не дают сменить ресторан
у заказа или блюда, если правило при этом нарушится.

Составной FK не выбран: для него в order_structure нужен restaurant_id, а он зависел бы от части
ключа (order_id) – нарушение 2НФ.
```

### Ловушка 4: `review` — полиморфизм (BR-9.1)

**Как реализована валидность `review.entity_id`:**

```
Полиморфизм (entity_type + entity_id), как в erd.md. FK нет: entity_id ссылается на одну из трех
таблиц в зависимости от entity_type. Валидность обеспечена так:

- 'заказ' – CHECK entity_id = order_id, а order_id – FK на "order";
- 'блюдо' и 'ресторан' – триггер review_entity_check проверяет, что объект существует;
- триггеры product_review_protect и restaurant_review_protect запрещают удалять блюдо и ресторан,
  на которые есть отзывы;
- UNIQUE (order_id, entity_type, entity_id) – один отзыв на объект в рамках заказа (BR-9.5).

То, что блюдо входит в состав заказа (BR-9.2), проверяет приложение.
```

---

## CHECK-ограничения

| Таблица | Ограничение | Условие | BR | Обоснование |
|---|---|---|---|---|
| `client` | `client_login_chk` | `btrim(login) <> ''` | BR-2.1, BR-11.3 | Клиент регистрируется по логину; пустая строка – то же отсутствие значения, которое запрещает BR-11.3 |
| `client` | `client_password_chk` | `password ~ '^[0-9a-f]{32}$'` | BR-2.3 | Пароль хранится как MD5: ровно 32 шестнадцатеричных символа |
| `client` | `client_phone_chk` | `phone_number ~ '^\+7[0-9]{10}$'` | BR-2.1, BR-2.2 | Телефон уникален; без единого формата один номер можно записать по-разному и обойти UNIQUE. Тип `varchar(12)`: `+7` и 10 цифр не помещаются в `char(11)` |
| `address` | `address_street_chk` | `btrim(street) <> ''` | BR-3.1, BR-11.3 | Улица обязательна |
| `address` | `address_house_chk` | `btrim(house_number) <> ''` | BR-3.1, BR-11.3 | Номер дома обязателен |
| `address` | `address_apartment_chk` | `apartment_office is null or btrim(apartment_office) <> ''` | BR-3.2 | Отсутствие квартиры или офиса – это `NULL`, а не пустая строка |
| `restaurant` | `restaurant_name_chk` | `btrim(restaurant_name) <> ''` | BR-4.1, BR-11.3 | Название обязательно |
| `restaurant` | `restaurant_details_chk` | `btrim(company_details) <> ''` | BR-4.5 | Реквизиты – обязательная юридическая информация |
| `restaurant` | `restaurant_work_time_chk` | `work_end > work_start` | BR-4.4 | Время закрытия позже времени открытия |
| `restaurant` | `restaurant_rating_chk` | `rating between 0 and 5` | BR-4.2 | Диапазон рейтинга ресторана; `NULL` проходит (BR-9.7) |
| `courier` | `courier_fio_chk` | `btrim(fio) <> ''` | BR-6.1 | У курьера есть ФИО |
| `courier` | `courier_phone_chk` | `phone_number ~ '^\+7[0-9]{10}$'` | BR-6.1 | Телефон курьера в том же формате, что у клиентов |
| `courier` | `courier_coefficient_chk` | `coefficient between 0.1 and 0.5` | BR-6.4 | Коэффициент от 0.1 до 0.5 включительно |
| `courier` | `courier_dismissed_chk` | `status <> 'уволен' or dismissal_date is not null` | BR-6.3 | Уволенный обязан иметь дату увольнения, работающий – нет |
| `courier` | `courier_dismissal_date_chk` | `dismissal_date >= hire_date` | BR-6.1, BR-6.3 | Увольнение не раньше найма |
| `courier_pay` | `courier_pay_month_chk` | `month between 1 and 12` | BR-10.1 | Выплата за календарный месяц |
| `courier_pay` | `courier_pay_amount_chk` | `amount >= 0` | BR-10.4 | Сумма зарплаты неотрицательна |
| `courier_pay` | `courier_pay_coefficient_chk` | `coefficient_used between 0.1 and 0.5` | BR-6.4, BR-10.2 | Примененный коэффициент лежит в допустимом диапазоне |
| `product_category` | `product_category_name_chk` | `btrim(product_category_name) <> ''` | BR-5.7 | Категория – справочник: идентификатор и название |
| `product` | `product_name_chk` | `btrim(product_name) <> ''` | BR-5.2 | У блюда есть название |
| `product` | `product_price_chk` | `price >= 0` | BR-5.3 | Цена неотрицательна |
| `product` | `product_rating_chk` | `rating between 0 and 5` | BR-5.4 | Диапазон рейтинга блюда; `NULL` проходит (BR-9.7) |
| `product` | `product_photo_url_chk` | `photo_url ~* '^https?://\S+$'` | BR-5.6 | Фотография – ссылка (URL) |
| `"order"` | `order_total_min_chk` | `total_amount >= 1000` | BR-1.8, BR-7.11 | Общая сумма заказа не менее 1000 ₽ |
| `"order"` | `order_delivery_time_chk` | `delivery_timestamp >= order_timestamp` | BR-7.13 | Окончание доставки не раньше создания заказа |
| `"order"` | `order_delivered_chk` | `status <> 'доставлен' or delivery_timestamp is not null` | BR-7.12 | У доставленного заказа время окончания доставки заполнено |
| `payment` | `payment_transaction_chk` | `btrim(transaction_ref) <> ''` | BR-8.2, BR-8.3 | Идентификатор транзакции обязателен |
| `order_structure` | `order_structure_quantity_chk` | `quantity > 0` | BR-7.15 | Количество положительное, может быть дробным (`numeric(8,3)`) |
| `review` | `review_rating_chk` | `rating between 1 and 5` | BR-9.4 | Рейтинг отзыва от 1 до 5 |
| `review` | `review_order_entity_chk` | `entity_type <> 'заказ' or entity_id = order_id` | BR-9.1, BR-9.2 | Отзыв на заказ ссылается именно на тот заказ, с которым связан |
| `review` | `review_photo_url_chk` | `photo_url ~* '^https?://\S+$'` | BR-9.3, BR-5.6 | Фотография отзыва – ссылка, как и у блюда |

---

## UNIQUE-ограничения

| Таблица | Столбцы | BR | Обоснование |
|---|---|---|---|
| `client` | `(login)` | BR-2.2 | Логин уникален |
| `client` | `(phone_number)` | BR-2.2 | Телефон уникален |
| `client_address` | PK `(client_id, address_id)` | BR-2.5 | Один адрес нельзя привязать к клиенту дважды |
| `restaurant` | `(address_id)` | BR-3.3, BR-3.4 | Два ресторана не делят один адрес |
| `courier_pay` | PK `(year, month, courier_id)` | BR-10.3 | Одна выплата курьеру за месяц |
| `payment` | `(transaction_ref)` | BR-8.3 | Идентификатор транзакции уникален |
| `payment` | `(order_id) WHERE status = 'успех'` – частичный уникальный индекс `payment_one_success_uq` | BR-8.1 | У заказа не больше одной успешной попытки; в тестовых данных она ровно одна |
| `order_structure` | PK `(order_id, product_id)` | BR-7.16 | Одно блюдо не встречается в заказе дважды |
| `review` | `(order_id, entity_type, entity_id)` | BR-9.5 | В рамках заказа – не больше одного отзыва на каждый объект |
| `"order"` | `(order_id, total_amount)` | BR-8.4 | Технический: цель составного FK из `payment`, чтобы сумма попытки равнялась сумме заказа |

---

## FK-ограничения

| Таблица | Столбцы | → Таблица | ON DELETE | BR | Обоснование |
|---|---|---|---|---|---|
| `client_address` | `client_id` | `client` | CASCADE | BR-2.4 | Связь принадлежит клиенту: при удалении клиента удаляется связь, а не адрес (BR-3.5) |
| `client_address` | `address_id` | `address` | RESTRICT | BR-2.4, BR-3.5 | Используемый адрес не удаляется |
| `restaurant` | `address_id` | `address` | RESTRICT | BR-3.3, BR-3.5 | У ресторана ровно один адрес; адрес не удаляется |
| `product` | `restaurant_id` | `restaurant` | RESTRICT | BR-5.1 | Блюдо принадлежит ровно одному ресторану |
| `product` | `product_category_id` | `product_category` | RESTRICT | BR-5.1, BR-5.7 | Блюдо относится ровно к одной категории |
| `courier_pay` | `courier_id` | `courier` | RESTRICT | BR-10.2 | Выплата начислена конкретному курьеру; история выплат сохраняется |
| `"order"` | `client_id` | `client` | RESTRICT | BR-7.1, BR-7.2 | Заказ оформляет один клиент |
| `"order"` | `restaurant_id` | `restaurant` | RESTRICT | BR-7.2 | Заказ привязан к одному ресторану |
| `"order"` | `courier_id` | `courier` | RESTRICT | BR-7.5, BR-1.3 | Доставку выполняет курьер |
| `"order"` | `address_id` | `address` | RESTRICT | BR-7.4, BR-3.5 | Доставка по одному адресу; история заказов сохраняется |
| `"order"` | `(client_id, address_id)` | `client_address` | RESTRICT | BR-7.4 | Адрес доставки – один из адресов этого клиента |
| `payment` | `order_id` | `"order"` | RESTRICT | BR-8.1 | Попытка оплаты относится к заказу |
| `payment` | `(order_id, amount)` | `"order" (order_id, total_amount)` | RESTRICT, ON UPDATE CASCADE | BR-8.4 | Сумма попытки равна общей сумме заказа |
| `order_structure` | `order_id` | `"order"` | CASCADE | BR-7.14 | Позиция – часть заказа и без него не существует |
| `order_structure` | `product_id` | `product` | RESTRICT | BR-7.14 | Позиция – это блюдо; заказанное блюдо не удаляется |
| `review` | `client_id` | `client` | RESTRICT | BR-9.1 | Отзыв оставляет клиент |
| `review` | `order_id` | `"order"` | RESTRICT | BR-9.2 | Отзыв всегда связан с заказом |

---

## NOT NULL (только бизнес-обязательные)

| Таблица | Столбец | BR | Обоснование |
|---|---|---|---|
| `"order"` | `courier_id` | BR-1.3, BR-7.5 | Самовывоза нет, каждый заказ доставляет курьер |
| `"order"` | `description` | BR-11.3 | Пустой комментарий к заказу бизнес не разрешает, а по BR-11.3 обязательно все, что не разрешено явно |
| `"order"` | `pay_status` | BR-7.8 | У заказа всегда есть агрегированный статус оплаты (до первой попытки – `'ожидает'`) |
| `restaurant` | `description`, `company_details` | BR-4.1, BR-4.5 | Описание и реквизиты – обязательные атрибуты ресторана |
| `product` | `description` | BR-5.2 | У блюда есть описание |
| `review` | `description` | BR-9.3 | У отзыва есть текст |
| `courier` | `hire_date` | BR-6.1 | У курьера есть дата найма |
| `payment` | все атрибуты попытки | BR-8.2 | У каждой попытки есть тип, сумма, идентификатор, дата и время, статус |

---

## NULL (осознанно разрешено)

| Таблица | Столбец | BR | Почему NULL |
|---|---|---|---|
| `address` | `apartment_office` | BR-3.2, BR-11.3 | У частного дома или отдельного входа квартиры и офиса нет |
| `product` | `photo_url` | BR-5.6, BR-11.3 | Фотография блюда необязательна |
| `review` | `photo_url` | BR-9.3, BR-11.3 | Фотография отзыва необязательна |
| `courier` | `dismissal_date` | BR-6.3, BR-11.3 | У работающего курьера даты увольнения нет |
| `"order"` | `delivery_timestamp` | BR-7.12, BR-11.3 | До доставки время окончания доставки не заполнено |
| `product` | `rating` | BR-9.7 | Нет отзывов – рейтинг `NULL` |
| `restaurant` | `rating` | BR-9.7 | Нет отзывов – рейтинг `NULL` |

---

## DEFAULT и GENERATED

| Таблица | Столбец | Что | Обоснование |
|---|---|---|---|
| все таблицы | `*_id` (PK) | `DEFAULT exts.uuid_generate_v4()` | BR-11.1: UUID генерируются на сервере через `exts` |
| `courier` | `coefficient` | `DEFAULT 0.1` | BR-6.5: начальный коэффициент нового курьера |
| `courier` | `status`, `hire_date` | `DEFAULT 'свободен'`, `DEFAULT current_date` | Новый курьер нанят сегодня и свободен |
| `restaurant` | `status` | `DEFAULT 'активен'` | Новый ресторан-партнер начинает работать |
| `product` | `status` | `DEFAULT 'доступно'` | Новое блюдо доступно к заказу |
| `"order"` | `status` | `DEFAULT 'создан'` | Первый статус жизненного цикла заказа (BR-7.7) |
| `"order"` | `pay_status` | `DEFAULT 'ожидает'` | Попыток оплаты еще нет (BR-8.7) |
| `payment` | `status` | `DEFAULT 'в_обработке'` | Новая попытка в обработке (BR-8.2) |
| `"order"`, `payment`, `review` | `order_timestamp`, `transaction_timestamp`, `review_timestamp` | `DEFAULT localtimestamp` | BR-11.2: время сервера, тип `timestamp` без часового пояса |
| `"order"` | `commission` | `GENERATED ALWAYS AS (round(order_amount * 0.10, 2)) STORED` | BR-1.4, BR-7.10: комиссия – ровно 10% от суммы без комиссии; значение считает СУБД, записать неверное нельзя |
| `"order"` | `total_amount` | `GENERATED ALWAYS AS (order_amount + round(order_amount * 0.10, 2)) STORED` | BR-7.10: общая сумма = сумма без комиссии + комиссия |

---

## Нормализация (3НФ)

```
1НФ: атрибуты атомарны, повторяющихся групп нет: адреса клиентов, позиции заказа, попытки оплаты
и выплаты вынесены в отдельные таблицы.
2НФ: в таблицах с составным ключом (client_address, order_structure, courier_pay) неключевые
атрибуты зависят от всего ключа.
3НФ: транзитивных зависимостей нет; категории и адреса – отдельные таблицы.

Особые случаи:
- order.commission и order.total_amount – GENERATED ALWAYS ... STORED: считает СУБД, разойтись
  с order_amount они не могут.
- product.rating и restaurant.rating – агрегаты по отзывам, осознанная денормализация для быстрого
  чтения; согласованность держит триггер rating_change.
- order.pay_status – агрегат по попыткам оплаты, его держит триггер payment_pay_status_change (BR-8.7).
- review.entity_id + entity_type – полиморфная ссылка, 3НФ не нарушает (см. ловушку 4).
```

---

## Повторный вызов `insert_test_data`

Данные добавляются, прежние не меняются: каждый вызов создает свой набор клиентов, курьеров, ресторанов, блюд и адресов и связывает новые заказы только с ними.
