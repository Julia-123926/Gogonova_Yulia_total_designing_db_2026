-- FOOD-104. Добавление блюда

CREATE OR REPLACE PROCEDURE ygogonova_food.add_product(
    p_restaurant_id uuid,
    p_product_category_id uuid,
    p_name varchar,
    p_price numeric,
    p_rating numeric,
    p_status ygogonova_food.product_status,
    p_description text,
    p_photo_url text DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM ygogonova_food.restaurant
        WHERE restaurant_id = p_restaurant_id
    ) THEN
        RAISE EXCEPTION 'Ресторан не найден';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM ygogonova_food.product_category
        WHERE product_category_id = p_product_category_id
    ) THEN
        RAISE EXCEPTION 'Категория не найдена';
    END IF;

    IF p_price IS NULL OR p_price < 0 THEN
        RAISE EXCEPTION 'Цена должна быть неотрицательной';
    END IF;

    IF p_rating < 0 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Рейтинг должен быть от 0 до 5';
    END IF;

    INSERT INTO ygogonova_food.product (
        restaurant_id,
        product_category_id,
        product_name,
        price,
        rating,
        status,
        description,
        photo_url
    )
    VALUES (
        p_restaurant_id,
        p_product_category_id,
        p_name,
        p_price,
        p_rating,
        p_status,
        p_description,
        p_photo_url
    );
END;
$$;