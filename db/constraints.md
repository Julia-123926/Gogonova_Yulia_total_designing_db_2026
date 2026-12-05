# Обоснование ограничений

Схема `ygogonova_food`, PostgreSQL 16.10.
BR — номера правил из `docs/company-rules.md`.

## ENUM-типы

8 типов по BR-11.5. Значения не изменены.

| Тип | Значения | BR |
|---|---|---|
| `restaurant_status` | активен, неактивен | BR-4.3 |
| `product_status` | доступно, нет_в_наличии, архив | BR-5.5 |
| `courier_status` | свободен, занят, на_доставке, уволен | BR-6.2 |
| `order_status` | создан, готовится, в_доставке, доставлен, отменён | BR-7.7 |
| `order_pay_status` | ожидает, оплачен, ошибка | BR-7.9 |
| `payment_status` | успех, ошибка, в_обработке | BR-8.2 |
| `payment_type` | карта, наличные, безнал | BR-8.2 |
| `review_entity_type` | блюдо, ресторан, заказ | BR-9.1 |

## Решения по структуре базы

### 1. Платежи

BR-8.2, BR-8.3, BR-8.5, BR-8.6.

Добавлены `payment_type`, `amount`, `transaction_id`, `transaction_timestamp`, `status` — способ и сумма оплаты, ID, время и статус транзакции. `transaction_id` уникален. Способ оплаты хранится в `payment`, так как у заказа может быть несколько попыток оплаты. Реквизиты карт не хранятся.

### 2. Адрес заказа

BR-7.4.

Составной FK `order(client_id, address_id) → client_address(client_id, address_id)` проверяет принадлежность адреса клиенту.

### 3. Состав заказа

BR-7.3.

`check_order_restaurant()` сравнивает рестораны заказа и блюда. Три триггера проверяют добавление или изменение позиции и смену ресторана заказа или блюда. Если рестораны не совпадают, возникает ошибка.

### 4. Отзывы

BR-9.1, BR-9.2.

`entity_id` указывает на блюдо, ресторан или заказ в зависимости от `entity_type`. Обычный внешний ключ не подходит, так как объект отзыва может находиться в разных таблицах. `check_review()` при записи проверяет автора и объект отзыва по заказу. Последующие изменения связанных записей не контролируются.

## CHECK

27 ограничений. Проверки непустых коротких строк и согласованности дат — дополнительные решения по BR-11.4, BR-11.6 и правилам соответствующих сущностей.

| Таблица | Столбец | Условие | BR | Обоснование |
|---|---|---|---|---|
| client | login | `btrim(login) != ''` | BR-2.1, BR-11.4 | Непустой логин. |
| client | password | `password ~ '^[0-9a-f]{32}$'` | BR-2.3 | Проверка формата MD5-хэша. |
| client | phone_number | `btrim(phone_number) != ''` | BR-2.1, BR-11.4 | Непустой телефон. |
| address | street | `btrim(street) != ''` | BR-3.1, BR-11.3 | Обязательная улица. |
| address | house_number | `btrim(house_number) != ''` | BR-3.1, BR-11.3 | Обязательный номер дома. |
| address | apartment_office | `apartment_office IS NULL OR btrim(apartment_office) != ''` | BR-3.2 | Если указано, не пустое. |
| restaurant | restaurant_name | `btrim(restaurant_name) != ''` | BR-4.1, BR-11.3 | Непустое название. |
| restaurant | rating | `rating BETWEEN 0 AND 5` | BR-4.2 | Диапазон рейтинга. |
| restaurant | work_start, work_end | `work_end > work_start` | BR-4.4 | Закрытие позже открытия. |
| product_category | product_category_name | `btrim(product_category_name) != ''` | BR-5.7, BR-11.3 | Непустое название. |
| product | product_name | `btrim(product_name) != ''` | BR-5.2, BR-11.3 | Непустое название. |
| product | price | `price >= 0` | BR-5.3 | Неотрицательная цена. |
| product | rating | `rating BETWEEN 0 AND 5` | BR-5.4 | Диапазон рейтинга. |
| courier | fio | `btrim(fio) != ''` | BR-6.1, BR-11.3 | Непустое ФИО. |
| courier | phone_number | `btrim(phone_number) != ''` | BR-6.1, BR-11.3 | Непустой телефон. |
| courier | coefficient | `coefficient BETWEEN 0.1 AND 0.5` | BR-6.4 | Диапазон коэффициента. |
| courier | hire_date, dismissal_date | `dismissal_date IS NULL OR dismissal_date >= hire_date` | BR-6.1, BR-6.3 | Даты работы не противоречат друг другу; это дополнительная проверка. |
| courier | status, dismissal_date | `(status = 'уволен' AND dismissal_date IS NOT NULL) OR (status != 'уволен' AND dismissal_date IS NULL)` | BR-6.3, BR-11.3 | Дата обязательна у уволенных; для остальных выбрано NULL. |
| courier_pay | month | `month BETWEEN 1 AND 12` | BR-10.1 | Календарный месяц. |
| courier_pay | amount | `amount >= 0` | BR-10.4 | Неотрицательная выплата. |
| courier_pay | coefficient_used | `coefficient_used BETWEEN 0.1 AND 0.5` | BR-6.4, BR-10.2 | Допустимый коэффициент месяца. |
| order | total_amount | `total_amount >= 1000` | BR-7.11, BR-1.8 | Минимум заказа. |
| order | delivery_timestamp, order_timestamp | `delivery_timestamp >= order_timestamp` | BR-7.13 | Доставка не раньше заказа; NULL допустим. |
| order | status, delivery_timestamp | `(status = 'доставлен' AND delivery_timestamp IS NOT NULL) OR (status != 'доставлен' AND delivery_timestamp IS NULL)` | BR-7.12 | Время только у доставленных. |
| order_structure | quantity | `quantity > 0` | BR-7.15 | Положительное количество. |
| payment | amount | `amount >= 1000` | BR-8.4, BR-7.11 | Минимум суммы заказа. |
| review | rating | `rating BETWEEN 1 AND 5` | BR-9.4 | Диапазон оценки. |

## UNIQUE

7 ограничений UNIQUE, 1 частичный уникальный индекс и 3 составных первичных ключа.

| Таблица | Столбцы | BR | Обоснование |
|---|---|---|---|
| client | login | BR-2.2 | Уникальный логин. |
| client | phone_number | BR-2.2 | Уникальный телефон. |
| address | street, house_number, apartment_office | BR-3.3, BR-3.4 | Один физический адрес; NULL учитывается. |
| restaurant | address_id | BR-3.3 | Один ресторан на адрес. |
| client_address | client_id, address_id — PK | BR-2.5 | Уникальная пара клиент–адрес. |
| courier_pay | year, month, courier_id — PK | BR-10.3 | Одна выплата в месяц. |
| order_structure | order_id, product_id — PK | BR-7.16 | Одно блюдо в заказе без повторов. |
| order | order_id, total_amount | BR-8.4 | Ключ для FK суммы платежа. |
| payment | transaction_id | BR-8.3 | Уникальная транзакция. |
| payment | order_id, только WHERE status = 'успех' | BR-8.1 | Не более одной успешной оплаты. |
| review | order_id, entity_type, entity_id | BR-9.5 | Один отзыв на объект в заказе. |

## FK

| Таблица | Столбцы | Ссылка | BR | Обоснование |
|---|---|---|---|---|
| client_address | client_id | client (client_id) | BR-2.4 | Существующий клиент. |
| client_address | address_id | address (address_id) | BR-2.4 | Существующий адрес. |
| restaurant | address_id | address (address_id) | BR-3.3 | Адрес ресторана. |
| product | restaurant_id | restaurant (restaurant_id) | BR-5.1 | Ресторан блюда. |
| product | product_category_id | product_category (product_category_id) | BR-5.1 | Категория блюда. |
| courier_pay | courier_id | courier (courier_id) | BR-10.2 | Курьер выплаты. |
| order | courier_id | courier (courier_id) | BR-7.5 | Курьер заказа. |
| order | client_id | client (client_id) | BR-7.2 | Клиент заказа. |
| order | address_id | address (address_id) | BR-7.4 | Адрес доставки. |
| order | restaurant_id | restaurant (restaurant_id) | BR-7.2 | Ресторан заказа. |
| order | client_id, address_id | client_address (client_id, address_id) | BR-7.4 | Адрес клиента. |
| order_structure | order_id | order (order_id) | BR-7.14 | Заказ позиции. |
| order_structure | product_id | product (product_id) | BR-7.14 | Блюдо позиции. |
| payment | order_id | order (order_id) | BR-8.1 | Заказ платежа. |
| payment | order_id, amount | order (order_id, total_amount) | BR-8.4 | Совпадение суммы оплаты и заказа. |
| review | client_id | client (client_id) | BR-9.2 | Автор отзыва. |
| review | order_id | order (order_id) | BR-9.2 | Заказ отзыва. |

17 FK. Простые FK для `order.client_id`, `order.address_id` и `payment.order_id` сохранены по ERD, хотя часть проверок дублируется. Каскадное удаление не используется — BR-3.5.

## NOT NULL

| Таблица | Столбец | BR | Обоснование |
|---|---|---|---|
| client | login, password, phone_number | BR-2.1 | Данные регистрации. |
| restaurant | description, company_details, work_start, work_end, status | BR-4.1, BR-4.4, BR-11.3 | Данные ресторана. |
| product | price, description, status | BR-5.2, BR-11.3 | Данные блюда. |
| courier | hire_date, coefficient, status | BR-6.1, BR-6.4 | Учёт и оплата курьера. |
| courier_pay | amount, coefficient_used | BR-10.2 | История выплат. |
| order | order_timestamp, order_amount, commission, total_amount, status, pay_status, description | BR-7.1, BR-7.6, BR-7.8, BR-7.10, BR-11.3; ERD | Данные заказа. |
| payment | payment_type, amount, transaction_id, transaction_timestamp, status | BR-8.2 | Данные транзакции. |
| review | entity_id, entity_type, review_timestamp, description, rating | BR-9.1, BR-9.3 | Данные отзыва. |

## NULL

| Таблица | Столбец | BR | Почему NULL |
|---|---|---|---|
| address | apartment_office | BR-3.2 | Квартира или офис необязательны. |
| courier | dismissal_date | BR-6.3, BR-11.3 | Курьер не уволен. |
| order | delivery_timestamp | BR-7.12 | Заказ не доставлен. |
| product | photo_url | BR-5.6 | Фото необязательно. |
| review | photo_url | BR-9.3 | Фото необязательно. |
| product, restaurant | rating | BR-9.7 | Нет отзывов. |

## DEFAULT и GENERATED

| Таблица | Столбец | Что | Обоснование |
|---|---|---|---|
| client, address, restaurant, courier, product_category, product, order, payment, review | собственный первичный UUID | `DEFAULT exts.uuid_generate_v4()` | BR-11.1: генерация UUID. |
| courier | coefficient | `DEFAULT 0.1` | BR-6.5: начальный коэффициент. |
| order | status | `DEFAULT 'создан'` | BR-7.7: начальный статус. |
| order | pay_status | `DEFAULT 'ожидает'` | BR-7.9, BR-8.7: ожидание оплаты. |
| order, payment, review | order_timestamp, transaction_timestamp, review_timestamp соответственно | `DEFAULT localtimestamp` | BR-11.2, BR-7.1, BR-8.2, BR-9.3: время записи по умолчанию. |
| order | commission | `GENERATED ALWAYS AS (round(order_amount * 0.10, 2)) STORED` | BR-1.4, BR-7.10: комиссия 10%. |
| order | total_amount | `GENERATED ALWAYS AS (order_amount + round(order_amount * 0.10, 2)) STORED` | BR-7.10: сумма с комиссией. |
| address, courier, order, product, restaurant, review | необязательные поля | NULL (явно или неявно) | См. раздел NULL. |

BR-11.6: `varchar` для коротких строк, `char(12)` для телефона, `text` для описаний, `numeric` с двумя знаками для денег и тремя для количества. Время без часового пояса — BR-11.2. Имя `"order"` в кавычках (BR-13.1).

## Нормализация

Основные таблицы построены с учётом третьей нормальной формы: данные справочников хранятся отдельно, неключевые поля зависят от ключей. Полной 3НФ во всей схеме нет из-за перечисленных ниже зависимостей. Связи многие-ко-многим вынесены в `client_address` и `order_structure`. Количество зависит от пары заказ–блюдо, выплата — от курьера, года и месяца. Есть исключения:

- `commission` и `total_amount` зависят от `order_amount`. Они вычисляются автоматически, чтобы не было расхождений в суммах.
- `product.rating` и `restaurant.rating` хранят среднюю оценку для быстрого чтения. Триггер `rating_change` пересчитывает её при изменении отзывов — BR-9.6, BR-9.7.
- `review.client_id` зависит от `order_id`, но оставлен по исходной ERD. Это отступление от 3НФ. Соответствие проверяет триггер.
- `review.entity_id` и `entity_type` позволяют хранить отзывы на разные объекты в одной таблице. Связь проверяет триггер.

## Генератор и проверки

`insert_test_data(value)` добавляет новые записи, не удаляя старые. Для уникальных логинов и адресов используется UUID набора данных, для телефона клиента — проверка совпадений. При `value = 10` создаются 10 клиентов, курьеров, категорий и ресторанов; по 50 адресов, блюд, заказов, платежей и отзывов; 40 связей клиент–адрес, 100 позиций и 60 выплат. BR-11.7, BR-10.7.

`erase_test_data()` удаляет записи в порядке зависимостей, сохраняя структуру базы. Повторные вызовы генератора и очистки проверены.

BR-6.6, BR-7.14, BR-7.10, BR-8.1 и BR-8.7: активный курьер, непустой состав, сумма блюд, одна успешная оплата и статус оплаты обеспечиваются генератором. В произвольных ручных изменениях эти правила не гарантируются полностью. Частичный уникальный индекс запрещает вторую успешную оплату, но не требует наличия первой. Автоматического пересчёта `pay_status` при изменении платежей нет.

После `add_product` начальный рейтинг может быть задан без отзывов; при изменении отзывов рейтинг пересчитывает триггер. Проверка формата MD5 относится к учебной схеме; для реальных паролей такой способ хранения не подходит.

Резервная копия восстановлена в `foodexpress_test`. Проверены генерация, очистка, добавление блюда, рейтинги, статистика, расчёт выплат и финансовый отчёт под `inspector`. Результаты отдельных тестов фиксируются в `tests.md`.
