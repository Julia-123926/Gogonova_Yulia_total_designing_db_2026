-- FOOD-101. Платежи и отзывы

DO $$
BEGIN

    -- Платежи
    CREATE TABLE ygogonova_food.payment (
        payment_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        order_id uuid NOT NULL
            REFERENCES ygogonova_food."order"(order_id),

        payment_type ygogonova_food.payment_type NOT NULL,

        amount numeric(13,2) NOT NULL
            CHECK (amount >= 1000),

        transaction_id uuid NOT NULL UNIQUE,

        transaction_timestamp timestamp NOT NULL
            DEFAULT localtimestamp,

        status ygogonova_food.payment_status NOT NULL
    );

    -- Не более одной успешной оплаты на заказ
    CREATE UNIQUE INDEX payment_success_unique
        ON ygogonova_food.payment(order_id)
        WHERE status = 'успех';

    -- Отзывы
    CREATE TABLE ygogonova_food.review (
        review_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        client_id uuid NOT NULL
            REFERENCES ygogonova_food.client(client_id),

        review_timestamp timestamp NOT NULL
            DEFAULT localtimestamp,

        entity_id uuid NOT NULL,

        entity_type ygogonova_food.review_entity_type NOT NULL,

        order_id uuid NOT NULL
            REFERENCES ygogonova_food."order"(order_id),

        description text NOT NULL,

        photo_url text,

        rating numeric(3,2) NOT NULL
            CHECK (rating BETWEEN 1 AND 5),

        UNIQUE (order_id, entity_type, entity_id)
    );

END;
$$;

-- Дополнительные ограничения целостности

DO $setup$
BEGIN

    -- BR-8.4. Сумма платежа равна сумме заказа
    ALTER TABLE ygogonova_food."order"
        ADD UNIQUE (order_id, total_amount);

    ALTER TABLE ygogonova_food.payment
        ADD FOREIGN KEY (order_id, amount)
        REFERENCES ygogonova_food."order"(
            order_id, total_amount
        );

    -- BR-9.2. Проверка объекта отзыва
    CREATE OR REPLACE FUNCTION ygogonova_food.check_review()
    RETURNS trigger
    LANGUAGE plpgsql
    AS $func$
    BEGIN
        IF NOT EXISTS (
            SELECT 1
            FROM ygogonova_food."order" o
            WHERE o.order_id = NEW.order_id
              AND o.client_id = NEW.client_id
              AND (
                  (NEW.entity_type = 'заказ'
                   AND NEW.entity_id = o.order_id)

                  OR

                  (NEW.entity_type = 'ресторан'
                   AND NEW.entity_id = o.restaurant_id)

                  OR

                  (NEW.entity_type = 'блюдо'
                   AND EXISTS (
                       SELECT 1
                       FROM ygogonova_food.order_structure os
                       WHERE os.order_id = o.order_id
                         AND os.product_id = NEW.entity_id
                   ))
              )
        ) THEN
            RAISE EXCEPTION 'Некорректный объект отзыва';
        END IF;

        RETURN NEW;
    END;
    $func$;

    CREATE OR REPLACE TRIGGER review_entity_check
    BEFORE INSERT OR UPDATE
    ON ygogonova_food.review
    FOR EACH ROW
    EXECUTE FUNCTION ygogonova_food.check_review();

END;
$setup$;