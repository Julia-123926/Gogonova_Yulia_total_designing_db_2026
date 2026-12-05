-- FOOD-102. Генерация тестовых данных

CREATE OR REPLACE PROCEDURE ygogonova_food.insert_test_data(value int)
LANGUAGE plpgsql
AS $$
DECLARE
    i integer;
    j integer;
    k integer;

    v_client_id uuid;
    v_address_id uuid;
    v_restaurant_id uuid;
    v_category_id uuid;
    v_courier_id uuid;
    v_product_id uuid;
    v_order_id uuid;
    v_entity_id uuid;

    v_addresses uuid[];
    v_products uuid[];
    v_prices numeric[];

    v_price numeric;
    v_order_amount numeric;
    v_total_amount numeric;

    v_courier_status ygogonova_food.courier_status;
    v_order_status ygogonova_food.order_status;
    v_entity_type ygogonova_food.review_entity_type;

    v_hire_date date;
    v_dismissal_date date;
    v_order_time timestamp;
    v_delivery_time timestamp;

    v_phone text;
    v_batch text;
    v_month date;
    v_coefficient numeric(3,2);
    v_delivered integer;
    v_commission_sum numeric;

BEGIN
    IF value IS NULL OR value <= 0 THEN
        RAISE EXCEPTION 'Количество должно быть больше нуля';
    END IF;

    v_batch := exts.uuid_generate_v4()::text;

    FOR i IN 1..value LOOP

        -- Клиенты
        LOOP
            v_phone := '+7' || lpad(
                floor(random() * 10000000000)::bigint::text,
                10, '0'
            );

            EXIT WHEN NOT EXISTS (
                SELECT 1
                FROM ygogonova_food.client
                WHERE phone_number = v_phone
            );
        END LOOP;

        INSERT INTO ygogonova_food.client (
            login, password, phone_number
        )
        VALUES (
            'client_' || v_batch || '_' || i,
            md5(random()::text),
            v_phone
        )
        RETURNING client_id INTO v_client_id;

        -- Курьеры
        v_courier_status :=
            (enum_range(NULL::ygogonova_food.courier_status))[
                floor(random() * 4)::int + 1
            ];

        IF i = 1 THEN
            v_courier_status := 'свободен';
        END IF;

        v_hire_date := current_date - 179;

        IF v_courier_status = 'уволен' THEN
            v_dismissal_date :=
                current_date - floor(random() * 30)::int;
        ELSE
            v_dismissal_date := NULL;
        END IF;

        INSERT INTO ygogonova_food.courier (
            fio, phone_number, status,
            hire_date, dismissal_date, coefficient
        )
        VALUES (
            'Курьер ' || i,
            '+7' || lpad(
                floor(random() * 10000000000)::bigint::text,
                10, '0'
            ),
            v_courier_status,
            v_hire_date,
            v_dismissal_date,
            0.1
        )
        RETURNING courier_id INTO v_courier_id;

        -- Категории блюд
        INSERT INTO ygogonova_food.product_category (
            product_category_name
        )
        VALUES ('Категория ' || i)
        RETURNING product_category_id INTO v_category_id;

        -- Адрес ресторана
        INSERT INTO ygogonova_food.address (
            street, house_number, apartment_office
        )
        VALUES ('Улица ' || v_batch, i::text, NULL)
        RETURNING address_id INTO v_address_id;

        -- Ресторан
        INSERT INTO ygogonova_food.restaurant (
            restaurant_name, address_id, description,
            work_start, work_end, company_details,
            rating, status
        )
        VALUES (
            'Ресторан ' || i,
            v_address_id,
            'Описание ресторана ' || i,
            '09:00',
            '22:00',
            'Тестовые реквизиты ' || i,
            NULL,
            (enum_range(NULL::ygogonova_food.restaurant_status))[
                floor(random() * 2)::int + 1
            ]
        )
        RETURNING restaurant_id INTO v_restaurant_id;

        -- Блюда
        v_products := ARRAY[]::uuid[];
        v_prices := ARRAY[]::numeric[];

        FOR j IN 1..5 LOOP

            v_price := 250 + floor(random() * 701);

            INSERT INTO ygogonova_food.product (
                product_name,
                product_category_id,
                price,
                restaurant_id,
                photo_url,
                rating,
                status,
                description
            )
            VALUES (
                'Блюдо ' || i || '_' || j,
                v_category_id,
                v_price,
                v_restaurant_id,
                NULL,
                NULL,
                (enum_range(NULL::ygogonova_food.product_status))[
                    floor(random() * 3)::int + 1
                ],
                'Описание блюда ' || j
            )
            RETURNING product_id INTO v_product_id;

            v_products := array_append(v_products, v_product_id);
            v_prices := array_append(v_prices, v_price);

        END LOOP;

        -- Адреса клиента
        v_addresses := ARRAY[]::uuid[];

        FOR j IN 1..4 LOOP

            INSERT INTO ygogonova_food.address (
                street, house_number, apartment_office
            )
            VALUES (
                'Улица ' || v_batch,
                i::text,
                j::text
            )
            RETURNING address_id INTO v_address_id;

            INSERT INTO ygogonova_food.client_address (
                client_id, address_id
            )
            VALUES (v_client_id, v_address_id);

            v_addresses := array_append(v_addresses, v_address_id);

        END LOOP;

        -- Заказы
        FOR j IN 1..5 LOOP

            v_order_status :=
                (enum_range(NULL::ygogonova_food.order_status))[
                    floor(random() * 5)::int + 1
                ];

            IF j = 1 THEN
                v_order_status := 'доставлен';
            END IF;

            v_order_time := localtimestamp -
                (1 + floor(random() * 149)) * interval '1 day';

            IF v_dismissal_date IS NOT NULL THEN
                v_order_time := least(
                    v_order_time,
                    v_dismissal_date::timestamp - interval '1 hour'
                );
            END IF;

            IF v_order_status = 'доставлен' THEN
                v_delivery_time :=
                    v_order_time + interval '30 minutes';
            ELSE
                v_delivery_time := NULL;
            END IF;

            k := j % 5 + 1;

            v_order_amount :=
                v_prices[j] * 2 + v_prices[k] * 2;

            INSERT INTO ygogonova_food."order" (
                courier_id,
                client_id,
                address_id,
                restaurant_id,
                order_timestamp,
                delivery_timestamp,
                order_amount,
                status,
                pay_status,
                description
            )
            VALUES (
                v_courier_id,
                v_client_id,
                v_addresses[(j - 1) % 4 + 1],
                v_restaurant_id,
                v_order_time,
                v_delivery_time,
                v_order_amount,
                v_order_status,
                'ожидает',
                'Тестовый заказ ' || j
            )
            RETURNING order_id, total_amount
            INTO v_order_id, v_total_amount;

            -- Состав заказа
            INSERT INTO ygogonova_food.order_structure (
                order_id, product_id, quantity
            )
            VALUES
                (v_order_id, v_products[j], 2),
                (v_order_id, v_products[k], 2);

            -- Платёж
            INSERT INTO ygogonova_food.payment (
                order_id,
                payment_type,
                amount,
                transaction_id,
                transaction_timestamp,
                status
            )
            VALUES (
                v_order_id,
                (enum_range(NULL::ygogonova_food.payment_type))[
                    floor(random() * 3)::int + 1
                ],
                v_total_amount,
                exts.uuid_generate_v4(),
                v_order_time,
                'успех'
            );

            UPDATE ygogonova_food."order"
            SET pay_status = 'оплачен'
            WHERE order_id = v_order_id;

            -- Отзыв
            v_entity_type :=
                (enum_range(NULL::ygogonova_food.review_entity_type))[
                    (j - 1) % 3 + 1
                ];

            IF v_entity_type = 'блюдо' THEN
                v_entity_id := v_products[j];
            ELSIF v_entity_type = 'ресторан' THEN
                v_entity_id := v_restaurant_id;
            ELSE
                v_entity_id := v_order_id;
            END IF;

            INSERT INTO ygogonova_food.review (
                client_id,
                review_timestamp,
                entity_id,
                entity_type,
                order_id,
                description,
                photo_url,
                rating
            )
            VALUES (
                v_client_id,
                v_order_time + interval '1 hour',
                v_entity_id,
                v_entity_type,
                v_order_id,
                'Тестовый отзыв ' || j,
                NULL,
                1 + floor(random() * 5)
            );

                END LOOP;

        -- Зарплаты курьеров
        v_coefficient := 0.1;

        FOR v_month IN
            SELECT generate_series(
                date_trunc('month', current_date) - interval '5 months',
                date_trunc('month', current_date),
                interval '1 month'
            )::date
        LOOP

            SELECT count(*), coalesce(sum(commission), 0)
            INTO v_delivered, v_commission_sum
            FROM ygogonova_food."order"
            WHERE courier_id = v_courier_id
              AND status = 'доставлен'
              AND order_timestamp >= v_month
              AND order_timestamp < v_month + interval '1 month';

            INSERT INTO ygogonova_food.courier_pay (
                year,
                month,
                courier_id,
                amount,
                coefficient_used
            )
            VALUES (
                extract(year FROM v_month)::int,
                extract(month FROM v_month)::int,
                v_courier_id,
                round(v_commission_sum * v_coefficient, 2),
                v_coefficient
            );

            IF v_dismissal_date IS NULL
               OR v_month < date_trunc('month', v_dismissal_date)
            THEN
                v_coefficient := CASE
                    WHEN v_delivered <= 150 THEN 0.1
                    WHEN v_delivered <= 250 THEN 0.2
                    WHEN v_delivered <= 500 THEN 0.3
                    ELSE 0.5
                END;
            END IF;

        END LOOP;

        IF v_courier_status != 'уволен' THEN
            UPDATE ygogonova_food.courier
            SET coefficient = v_coefficient
            WHERE courier_id = v_courier_id;
        END IF;

    END LOOP;

    -- Рейтинг блюд
    UPDATE ygogonova_food.product p
    SET rating = r.avg_rating
    FROM (
        SELECT entity_id, round(avg(rating), 2) AS avg_rating
        FROM ygogonova_food.review
        WHERE entity_type = 'блюдо'
        GROUP BY entity_id
    ) r
    WHERE p.product_id = r.entity_id;

    -- Рейтинг ресторанов
    UPDATE ygogonova_food.restaurant rest
    SET rating = r.avg_rating
    FROM (
        SELECT entity_id, round(avg(rating), 2) AS avg_rating
        FROM ygogonova_food.review
        WHERE entity_type = 'ресторан'
        GROUP BY entity_id
    ) r
    WHERE rest.restaurant_id = r.entity_id;

END;
$$;