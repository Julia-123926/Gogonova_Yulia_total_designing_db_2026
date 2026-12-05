-- FOOD-101. Курьеры и ежемесячные выплаты

DO $$
BEGIN

    -- Курьеры
    CREATE TABLE ygogonova_food.courier (
        courier_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        fio varchar(150) NOT NULL,
        phone_number char(12) NOT NULL,

        status ygogonova_food.courier_status
            NOT NULL,

        hire_date date NOT NULL,
        dismissal_date date DEFAULT NULL,
        coefficient numeric(3,2) NOT NULL DEFAULT 0.1,

        CONSTRAINT courier_fio_check
            CHECK (btrim(fio) != ''),

        CONSTRAINT courier_phone_check
            CHECK (btrim(phone_number) != ''),

        CONSTRAINT courier_coefficient_check
            CHECK (coefficient BETWEEN 0.1 AND 0.5),

        CONSTRAINT courier_dates_check
            CHECK (
                dismissal_date IS NULL
                OR dismissal_date >= hire_date
            ),

        CONSTRAINT courier_dismissal_check
            CHECK (
                (status = 'уволен' AND dismissal_date IS NOT NULL)
                OR
                (status != 'уволен' AND dismissal_date IS NULL)
            )
    );

    -- Ежемесячные выплаты
    CREATE TABLE ygogonova_food.courier_pay (
        year integer NOT NULL,
        month integer NOT NULL,
        courier_id uuid NOT NULL,
        amount numeric(14,2) NOT NULL,
        coefficient_used numeric(3,2) NOT NULL,

        PRIMARY KEY (year, month, courier_id),

        CONSTRAINT courier_pay_month_check
            CHECK (month BETWEEN 1 AND 12),

        CONSTRAINT courier_pay_amount_check
            CHECK (amount >= 0),

        CONSTRAINT courier_pay_coefficient_check
            CHECK (coefficient_used BETWEEN 0.1 AND 0.5),

        CONSTRAINT courier_pay_courier_fk
            FOREIGN KEY (courier_id)
            REFERENCES ygogonova_food.courier(courier_id)
    );

END;
$$;