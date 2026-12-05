-- FOOD-101. Клиенты, адреса и их связи

DO $$
BEGIN

    -- Клиенты
    CREATE TABLE ygogonova_food.client (
        client_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        login varchar(100) NOT NULL UNIQUE,
        password varchar(32) NOT NULL,
        phone_number char(12) NOT NULL UNIQUE,

        CONSTRAINT client_login_check
            CHECK (btrim(login) != ''),

        CONSTRAINT client_password_check
            CHECK (password ~ '^[0-9a-f]{32}$'),

        CONSTRAINT client_phone_check
            CHECK (btrim(phone_number) != '')
    );

    -- Адреса
    CREATE TABLE ygogonova_food.address (
        address_id uuid PRIMARY KEY
            DEFAULT exts.uuid_generate_v4(),

        street varchar(150) NOT NULL,
        house_number varchar(20) NOT NULL,
        apartment_office varchar(20),

        CONSTRAINT address_street_check
            CHECK (btrim(street) != ''),

        CONSTRAINT address_house_check
            CHECK (btrim(house_number) != ''),

        CONSTRAINT address_apartment_check
            CHECK (
                apartment_office IS NULL
                OR btrim(apartment_office) != ''
            ),

        CONSTRAINT address_unique
            UNIQUE NULLS NOT DISTINCT
            (street, house_number, apartment_office)
    );

    -- Связь клиентов с адресами
    CREATE TABLE ygogonova_food.client_address (
        client_id uuid NOT NULL,
        address_id uuid NOT NULL,

        PRIMARY KEY (client_id, address_id),

        CONSTRAINT client_address_client_fk
            FOREIGN KEY (client_id)
            REFERENCES ygogonova_food.client(client_id),

        CONSTRAINT client_address_address_fk
            FOREIGN KEY (address_id)
            REFERENCES ygogonova_food.address(address_id)
    );

END;
$$;