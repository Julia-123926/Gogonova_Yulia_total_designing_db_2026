-- FOOD-101. Создание ENUM-типов

-- BR-4.3. Статус ресторана
CREATE TYPE ygogonova_food.restaurant_status AS ENUM (
    'активен',
    'неактивен'
);

-- BR-5.5. Статус блюда
CREATE TYPE ygogonova_food.product_status AS ENUM (
    'доступно',
    'нет_в_наличии',
    'архив'
);

-- BR-6.2. Статус курьера
CREATE TYPE ygogonova_food.courier_status AS ENUM (
    'свободен',
    'занят',
    'на_доставке',
    'уволен'
);

-- BR-7.7. Статус заказа
CREATE TYPE ygogonova_food.order_status AS ENUM (
    'создан',
    'готовится',
    'в_доставке',
    'доставлен',
    'отменён'
);

-- BR-7.9. Статус оплаты заказа
CREATE TYPE ygogonova_food.order_pay_status AS ENUM (
    'ожидает',
    'оплачен',
    'ошибка'
);

-- BR-8.2. Статус платежа
CREATE TYPE ygogonova_food.payment_status AS ENUM (
    'успех',
    'ошибка',
    'в_обработке'
);

-- BR-8.2. Тип оплаты
CREATE TYPE ygogonova_food.payment_type AS ENUM (
    'карта',
    'наличные',
    'безнал'
);

-- BR-9.1. Тип сущности отзыва
CREATE TYPE ygogonova_food.review_entity_type AS ENUM (
    'блюдо',
    'ресторан',
    'заказ'
);