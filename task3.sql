-- Задание 3
-- Реализовать триггер такой, что при вводе строки в таблице прокат, если сумма не указана, то она вычисляется.

ALTER TABLE rental ALTER COLUMN total_sum DROP NOT NULL;

-- Формула расчёта: weekly_price * rent_period * (1 - discount / 100)
CREATE OR REPLACE FUNCTION calcRentalTotalSum ( )
RETURNS TRIGGER
AS $$
DECLARE
    v_weekly_price NUMERIC(10, 2);
    v_discount     NUMERIC(5, 2);
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.total_sum IS NULL THEN
            SELECT weekly_price
            INTO v_weekly_price
            FROM item
            WHERE item_id = NEW.item_id;

            SELECT discount
            INTO v_discount
            FROM customer
            WHERE customer_id = NEW.customer_id;

            NEW.total_sum := ROUND(
                v_weekly_price * NEW.rent_period * (1 - COALESCE(v_discount, 0) / 100.0),
                2
            );
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS calcRentalTotalSumTrigger ON rental;

CREATE TRIGGER calcRentalTotalSumTrigger
BEFORE INSERT ON rental
FOR EACH ROW EXECUTE FUNCTION calcRentalTotalSum();


-- Очистка тестовых квитанций на случай повторного запуска
DELETE FROM rental WHERE rental_num IN (10024, 10025, 10026);

-- Сумма не указана вообще (столбец total_sum пропущен), клиент со скидкой 2% (Жалнин)
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period)
VALUES (10024, 1, 'Сентябрь', 1, 1, 2);

-- Сумма передана явно как NULL, клиент со скидкой 0% (Шерстнев)
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10025, 4, 'Сентябрь', 1, 1, 3, NULL);

-- Сумма указана вручную (15000) -> триггер не должен её перезаписывать
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10026, 4, 'Сентябрь', 1, 1, 3, 15000);

SELECT * FROM rental WHERE rental_num IN (10024, 10025, 10026) ORDER BY rental_num;
