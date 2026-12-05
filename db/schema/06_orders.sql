-- FOOD-101. Заказы и состав заказов

CREATE TABLE ygogonova_food."order" (
    order_id uuid PRIMARY KEY DEFAULT exts.uuid_generate_v4(),

    courier_id uuid NOT NULL
        REFERENCES ygogonova_food.courier(courier_id),

    client_id uuid NOT NULL
        REFERENCES ygogonova_food.client(client_id),

    address_id uuid NOT NULL
        REFERENCES ygogonova_food.address(address_id),

    restaurant_id uuid NOT NULL
        REFERENCES ygogonova_food.restaurant(restaurant_id),

    order_timestamp timestamp NOT NULL DEFAULT localtimestamp,
    delivery_timestamp timestamp,

    order_amount numeric(12,2) NOT NULL,

    commission numeric(12,2)
        GENERATED ALWAYS AS (
            round(order_amount * 0.10, 2)
        ) STORED NOT NULL,

    total_amount numeric(13,2)
        GENERATED ALWAYS AS (
            order_amount + round(order_amount * 0.10, 2)
        ) STORED NOT NULL,

    status ygogonova_food.order_status
        NOT NULL DEFAULT 'создан',

    pay_status ygogonova_food.order_pay_status
        NOT NULL DEFAULT 'ожидает',

    description text NOT NULL,

    CHECK (total_amount >= 1000),

    CHECK (delivery_timestamp >= order_timestamp),

    CHECK (
        (status = 'доставлен' AND delivery_timestamp IS NOT NULL)
        OR
        (status != 'доставлен' AND delivery_timestamp IS NULL)
    ),

    FOREIGN KEY (client_id, address_id)
        REFERENCES ygogonova_food.client_address(client_id, address_id)
);

CREATE TABLE ygogonova_food.order_structure (
    order_id uuid NOT NULL
        REFERENCES ygogonova_food."order"(order_id),

    product_id uuid NOT NULL
        REFERENCES ygogonova_food.product(product_id),

    quantity numeric(12,3) NOT NULL CHECK (quantity > 0),

    PRIMARY KEY (order_id, product_id)
);
-- BR-7.3. Все блюда должны быть из ресторана заказа

CREATE OR REPLACE FUNCTION ygogonova_food.check_order_restaurant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_id uuid;
    v_product_id uuid;
BEGIN
    IF TG_TABLE_NAME = 'order' THEN
        v_order_id := NEW.order_id;
    ELSIF TG_TABLE_NAME = 'product' THEN
        v_product_id := NEW.product_id;
    ELSE
        v_order_id := NEW.order_id;
        v_product_id := NEW.product_id;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM ygogonova_food.order_structure os
        JOIN ygogonova_food."order" o
            ON os.order_id = o.order_id
        JOIN ygogonova_food.product p
            ON os.product_id = p.product_id
        WHERE o.restaurant_id != p.restaurant_id
          AND (v_order_id IS NULL OR os.order_id = v_order_id)
          AND (v_product_id IS NULL OR os.product_id = v_product_id)
    ) THEN
        RAISE EXCEPTION 'Блюдо не принадлежит ресторану заказа';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER order_structure_restaurant_check
AFTER INSERT OR UPDATE ON ygogonova_food.order_structure
FOR EACH ROW
EXECUTE FUNCTION ygogonova_food.check_order_restaurant();

CREATE OR REPLACE TRIGGER order_restaurant_change_check
AFTER UPDATE OF restaurant_id ON ygogonova_food."order"
FOR EACH ROW
EXECUTE FUNCTION ygogonova_food.check_order_restaurant();

CREATE OR REPLACE TRIGGER product_restaurant_change_check
AFTER UPDATE OF restaurant_id ON ygogonova_food.product
FOR EACH ROW
EXECUTE FUNCTION ygogonova_food.check_order_restaurant();