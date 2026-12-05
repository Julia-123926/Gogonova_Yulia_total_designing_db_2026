-- FOOD-109. Права доступа

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'inspector'
    ) THEN
        CREATE USER inspector WITH PASSWORD 'NetoSQL2025';
    END IF;

    GRANT ALL PRIVILEGES
        ON SCHEMA ygogonova_food TO inspector;

    GRANT ALL PRIVILEGES
        ON ALL TABLES IN SCHEMA ygogonova_food TO inspector;

    GRANT ALL PRIVILEGES
        ON ALL SEQUENCES IN SCHEMA ygogonova_food TO inspector;

    GRANT EXECUTE
        ON ALL ROUTINES IN SCHEMA ygogonova_food TO inspector;

    GRANT USAGE
        ON SCHEMA information_schema TO inspector;

    GRANT USAGE
        ON SCHEMA pg_catalog TO inspector;

    GRANT USAGE
        ON SCHEMA exts TO inspector;

    GRANT EXECUTE
        ON FUNCTION exts.uuid_generate_v4() TO inspector;
END;
$$;