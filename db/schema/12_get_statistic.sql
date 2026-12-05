-- FOOD-106. Статистика ресторанов

CREATE OR REPLACE FUNCTION ygogonova_food.get_statistic()
RETURNS TABLE (
    restaurant_name text,
    best_product_name text,
    total_amount numeric,
    avg_amount numeric,
    best_user text
)
LANGUAGE sql
AS $$
    WITH delivered AS (
        SELECT order_id, restaurant_id, client_id, total_amount
        FROM ygogonova_food."order"
        WHERE status = 'доставлен'
    ),
    -- Сумма и средняя стоимость заказов
    amounts AS (
        SELECT d.restaurant_id,
               sum(d.total_amount) AS total_amount,
               avg(d.total_amount) AS avg_amount
        FROM delivered d
        GROUP BY d.restaurant_id
    ),
    -- Самое покупаемое блюдо
    best_products AS (
        SELECT DISTINCT ON (d.restaurant_id)
               d.restaurant_id,
               os.product_id
        FROM delivered d
        JOIN ygogonova_food.order_structure os
            ON d.order_id = os.order_id
        GROUP BY d.restaurant_id, os.product_id
        ORDER BY d.restaurant_id,
                 sum(os.quantity) DESC,
                 random()
    ),
    -- Самый активный клиент
    best_clients AS (
        SELECT DISTINCT ON (d.restaurant_id)
               d.restaurant_id,
               d.client_id
        FROM delivered d
        GROUP BY d.restaurant_id, d.client_id
        ORDER BY d.restaurant_id,
                 count(*) DESC,
                 random()
    )
    SELECT r.restaurant_name::text,
           p.product_name::text,
           coalesce(a.total_amount, 0),
           a.avg_amount,
           c.login::text
    FROM ygogonova_food.restaurant r
    LEFT JOIN amounts a
        ON r.restaurant_id = a.restaurant_id
    LEFT JOIN best_products bp
        ON r.restaurant_id = bp.restaurant_id
    LEFT JOIN ygogonova_food.product p
        ON bp.product_id = p.product_id
    LEFT JOIN best_clients bc
        ON r.restaurant_id = bc.restaurant_id
    LEFT JOIN ygogonova_food.client c
        ON bc.client_id = c.client_id
    ORDER BY r.restaurant_name;
$$;