-- FOOD-101. Рестораны, категории и блюда

DO $$
BEGIN

    -- Рестораны
    CREATE TABLE ygogonova_food.restaurant (
        restaurant_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        restaurant_name varchar(150) NOT NULL,
        address_id uuid NOT NULL UNIQUE,
        description text NOT NULL,
        work_start time NOT NULL,
        work_end time NOT NULL,
        company_details text NOT NULL,
        rating numeric(3,2) DEFAULT NULL,

        status ygogonova_food.restaurant_status
            NOT NULL,

        CONSTRAINT restaurant_name_check
            CHECK (btrim(restaurant_name) != ''),

        CONSTRAINT restaurant_rating_check
            CHECK (rating BETWEEN 0 AND 5),

        CONSTRAINT restaurant_work_time_check
            CHECK (work_end > work_start),

        CONSTRAINT restaurant_address_fk
            FOREIGN KEY (address_id)
            REFERENCES ygogonova_food.address(address_id)
    );

    -- Категории блюд
    CREATE TABLE ygogonova_food.product_category (
        product_category_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        product_category_name varchar(100) NOT NULL,

        CONSTRAINT product_category_name_check
            CHECK (btrim(product_category_name) != '')
    );

    -- Блюда
    CREATE TABLE ygogonova_food.product (
        product_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        product_name varchar(150) NOT NULL,
        product_category_id uuid NOT NULL,
        price numeric(12,2) NOT NULL,
        restaurant_id uuid NOT NULL,
        photo_url text DEFAULT NULL,
        rating numeric(3,2) DEFAULT NULL,

        status ygogonova_food.product_status
            NOT NULL,

        description text NOT NULL,

        CONSTRAINT product_name_check
            CHECK (btrim(product_name) != ''),

        CONSTRAINT product_price_check
            CHECK (price >= 0),

        CONSTRAINT product_rating_check
            CHECK (rating BETWEEN 0 AND 5),

        CONSTRAINT product_category_fk
            FOREIGN KEY (product_category_id)
            REFERENCES ygogonova_food.product_category(
                product_category_id
            ),

        CONSTRAINT product_restaurant_fk
            FOREIGN KEY (restaurant_id)
            REFERENCES ygogonova_food.restaurant(
                restaurant_id
            )
    );

END;
$$;