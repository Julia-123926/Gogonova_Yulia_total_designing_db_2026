-- FOOD-103. Удаление тестовых данных

CREATE OR REPLACE PROCEDURE ygogonova_food.erase_test_data()
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM ygogonova_food.review;
    DELETE FROM ygogonova_food.payment;
    DELETE FROM ygogonova_food.order_structure;
    DELETE FROM ygogonova_food."order";
    DELETE FROM ygogonova_food.courier_pay;
    DELETE FROM ygogonova_food.product;
    DELETE FROM ygogonova_food.restaurant;
    DELETE FROM ygogonova_food.product_category;
    DELETE FROM ygogonova_food.client_address;
    DELETE FROM ygogonova_food.client;
    DELETE FROM ygogonova_food.courier;
    DELETE FROM ygogonova_food.address;
END;
$$;