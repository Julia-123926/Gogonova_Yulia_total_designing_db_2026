-- FOOD-105. Пересчёт рейтинга

CREATE OR REPLACE FUNCTION ygogonova_food.rating_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    -- Пересчёт для прежнего объекта отзыва
    IF TG_OP = 'UPDATE' OR TG_OP = 'DELETE' THEN

        IF OLD.entity_type = 'блюдо' THEN
            UPDATE ygogonova_food.product
            SET rating = (
                SELECT round(avg(rating), 2)
                FROM ygogonova_food.review
                WHERE entity_type = 'блюдо'
                  AND entity_id = OLD.entity_id
            )
            WHERE product_id = OLD.entity_id;

        ELSIF OLD.entity_type = 'ресторан' THEN
            UPDATE ygogonova_food.restaurant
            SET rating = (
                SELECT round(avg(rating), 2)
                FROM ygogonova_food.review
                WHERE entity_type = 'ресторан'
                  AND entity_id = OLD.entity_id
            )
            WHERE restaurant_id = OLD.entity_id;
        END IF;

    END IF;

    -- Пересчёт для нового объекта отзыва
    IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN

        IF NEW.entity_type = 'блюдо' THEN
            UPDATE ygogonova_food.product
            SET rating = (
                SELECT round(avg(rating), 2)
                FROM ygogonova_food.review
                WHERE entity_type = 'блюдо'
                  AND entity_id = NEW.entity_id
            )
            WHERE product_id = NEW.entity_id;

        ELSIF NEW.entity_type = 'ресторан' THEN
            UPDATE ygogonova_food.restaurant
            SET rating = (
                SELECT round(avg(rating), 2)
                FROM ygogonova_food.review
                WHERE entity_type = 'ресторан'
                  AND entity_id = NEW.entity_id
            )
            WHERE restaurant_id = NEW.entity_id;
        END IF;

    END IF;

    RETURN NULL;
END;
$$;

CREATE OR REPLACE TRIGGER rating_change
AFTER INSERT OR UPDATE OR DELETE
ON ygogonova_food.review
FOR EACH ROW
EXECUTE FUNCTION ygogonova_food.rating_change();