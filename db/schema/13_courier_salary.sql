-- FOOD-107. Расчёт зарплат курьеров

CREATE OR REPLACE PROCEDURE ygogonova_food.courier_salary()
LANGUAGE plpgsql
AS $$
DECLARE
    c record;
    v_year integer;
    v_month integer;
    v_delivered integer;
    v_commission numeric;
    v_salary numeric;
    v_new_coefficient numeric;
BEGIN
    v_year := extract(year FROM current_date);
    v_month := extract(month FROM current_date);

    FOR c IN
        SELECT courier.courier_id,
               courier.status,
               coalesce(cp.coefficient_used, courier.coefficient)
                   AS coefficient
        FROM ygogonova_food.courier courier
        LEFT JOIN ygogonova_food.courier_pay cp
            ON courier.courier_id = cp.courier_id
            AND cp.year = v_year
            AND cp.month = v_month
    LOOP

        -- Количество доставок и сумма комиссий
        SELECT count(*), coalesce(sum(commission), 0)
        INTO v_delivered, v_commission
        FROM ygogonova_food."order"
        WHERE courier_id = c.courier_id
          AND status = 'доставлен'
          AND extract(year FROM order_timestamp) = v_year
          AND extract(month FROM order_timestamp) = v_month;

        -- Зарплата за текущий месяц
        v_salary := round(v_commission * c.coefficient, 2);

        -- Сохранение выплаты
        INSERT INTO ygogonova_food.courier_pay (
            year, month, courier_id,
            amount, coefficient_used
        )
        VALUES (
            v_year, v_month, c.courier_id,
            v_salary, c.coefficient
        )
        ON CONFLICT (year, month, courier_id)
        DO UPDATE SET
            amount = EXCLUDED.amount,
            coefficient_used = EXCLUDED.coefficient_used;

        -- Коэффициент на следующий месяц
        v_new_coefficient := CASE
            WHEN v_delivered <= 150 THEN 0.1
            WHEN v_delivered <= 250 THEN 0.2
            WHEN v_delivered <= 500 THEN 0.3
            ELSE 0.5
        END;

        -- Обновление работающих курьеров
        IF c.status != 'уволен' THEN
            UPDATE ygogonova_food.courier
            SET coefficient = v_new_coefficient
            WHERE courier_id = c.courier_id;
        END IF;

    END LOOP;
END;
$$;