-- Задание 1
-- Реализовать хранимую процедуру, возвращающую текстовую строку, содержащую информацию о заказчике (фамилия, район проживания,
-- дата, сумма и название последнего использованного пункта проката). Обработать ситуацию, когда никогда не пользовался прокатными пунктами.

CREATE OR REPLACE FUNCTION getCustomerInfo ( p_surname VARCHAR )
RETURNS TEXT
AS $$
DECLARE
    v_customer_id INT;
    v_surname VARCHAR(50);
    v_district VARCHAR(50);
    v_last_date VARCHAR(20);
    v_last_sum NUMERIC(12, 2);
    v_last_point VARCHAR(10);
    v_result TEXT;
BEGIN
    SELECT customer_id, surname, district
    INTO v_customer_id, v_surname, v_district
    FROM customer
    WHERE surname = p_surname;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Заказчик с фамилией % не найден в базе данных', p_surname;
    END IF;

    SELECT rental.rental_date, rental.total_sum, rental_point.point_num
    INTO v_last_date, v_last_sum, v_last_point
    FROM rental
    JOIN rental_point ON (rental.point_id = rental_point.point_id)
    WHERE rental.customer_id = v_customer_id
    ORDER BY rental.rental_num DESC
    LIMIT 1;

    IF NOT FOUND THEN
        v_result := 'Заказчик: ' || v_surname ||
                    ', район: ' || v_district ||
                    '. Прокатными пунктами никогда не пользовался.';
        RETURN v_result;
    END IF;

    v_result := 'Заказчик: ' || v_surname ||
                ', район: ' || v_district ||
                ', дата последнего проката: ' || v_last_date ||
                ', сумма: ' || v_last_sum || ' руб.' ||
                ', пункт проката: ' || v_last_point || '.';
    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Добавляем клиента без единого проката
INSERT INTO customer (customer_id, surname, district, discount)
VALUES (6, 'Иванов', 'Канавинский', 5)
ON CONFLICT (customer_id) DO NOTHING;

-- Заказчик есть и делал прокаты
SELECT * FROM getCustomerInfo('Шерстнев');

-- Заказчик есть, но никогда не пользовался прокатными пунктами
SELECT * FROM getCustomerInfo('Иванов');

-- Заказчика нет в базе данных
SELECT * FROM getCustomerInfo('Петров');
