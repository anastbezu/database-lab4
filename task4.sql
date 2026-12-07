-- Задание 4
-- Создать представление, содержащее поля:
-- номер заказа, имя клиента, скидка, название вещи, срок, стоимость.
-- Обеспечить возможность изменения предоставленной скидки. При этом должна быть пересчитана стоимость заказа.

CREATE OR REPLACE VIEW RentalOrderView (
    rental_num,
    customer_name,
    discount,
    item_name,
    rent_period,
    total_sum
) AS (
    SELECT
        rental.rental_num,
        customer.surname,
        customer.discount,
        item.name,
        rental.rent_period,
        rental.total_sum
    FROM rental
    LEFT OUTER JOIN customer ON (rental.customer_id = customer.customer_id)
    LEFT OUTER JOIN item ON (rental.item_id = item.item_id)
);

SELECT * FROM RentalOrderView ORDER BY rental_num;

CREATE OR REPLACE FUNCTION onUpdateRentalOrderView ( )
RETURNS TRIGGER
AS $$
DECLARE
    v_customer_id  INT;
    v_weekly_price NUMERIC(10, 2);
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.discount IS NULL THEN
            RAISE EXCEPTION 'Значение скидки не указано (NULL)';
        END IF;

        IF NEW.discount < 0 OR NEW.discount > 100 THEN
            RAISE EXCEPTION 'Некорректный размер скидки: %. Скидка должна быть от 0 до 100%%',
                            NEW.discount;
        END IF;

        IF NEW.discount IS NOT DISTINCT FROM OLD.discount THEN
            IF NEW.rental_num IS DISTINCT FROM OLD.rental_num
               OR NEW.customer_name IS DISTINCT FROM OLD.customer_name
               OR NEW.item_name IS DISTINCT FROM OLD.item_name
               OR NEW.rent_period IS DISTINCT FROM OLD.rent_period
               OR NEW.total_sum IS DISTINCT FROM OLD.total_sum THEN
                RAISE EXCEPTION 'Значение скидки не указано в запросе UPDATE (через представление можно изменять только скидку)';
            ELSE
                RAISE EXCEPTION 'Скидка не изменилась: новое значение (%) совпадает с текущим',
                                NEW.discount;
            END IF;
        END IF;

        SELECT rental.customer_id, item.weekly_price
        INTO v_customer_id, v_weekly_price
        FROM rental
        JOIN item ON (rental.item_id = item.item_id)
        WHERE rental.rental_num = OLD.rental_num;

        UPDATE customer
        SET discount = NEW.discount
        WHERE customer_id = v_customer_id;

        UPDATE rental
        SET total_sum = ROUND(
            v_weekly_price * OLD.rent_period * (1 - NEW.discount / 100.0),
            2
        )
        WHERE rental_num = OLD.rental_num;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS onUpdateRentalOrderViewTrigger ON RentalOrderView;

CREATE TRIGGER onUpdateRentalOrderViewTrigger
INSTEAD OF UPDATE ON RentalOrderView
FOR EACH ROW EXECUTE FUNCTION onUpdateRentalOrderView();


-- До изменений:
SELECT * FROM RentalOrderView WHERE rental_num = 10012;

-- Меняем скидку на 10% для заказа 10012
UPDATE RentalOrderView
SET discount = 10
WHERE rental_num = 10012;

SELECT * FROM RentalOrderView WHERE rental_num = 10012;

-- Обнуляем скидку для заказа 10012
UPDATE RentalOrderView
SET discount = 0
WHERE rental_num = 10012;

SELECT * FROM RentalOrderView WHERE rental_num = 10012;

-- Пытаемся установить ту же самую скидку (скидка не изменилась -> ошибка)
UPDATE RentalOrderView
SET discount = 0
WHERE rental_num = 10012;

-- В UPDATE передано NULL вместо скидки -> ошибка
UPDATE RentalOrderView
SET discount = NULL
WHERE rental_num = 10012;

-- В UPDATE вообще не указали скидку (попытка изменить другое поле) -> ошибка
UPDATE RentalOrderView
SET rent_period = 5
WHERE rental_num = 10012;

-- Пытаемся поставить некорректную скидку
UPDATE RentalOrderView
SET discount = 150
WHERE rental_num = 10012;

UPDATE RentalOrderView
SET discount = -5
WHERE rental_num = 10012;

-- Обновление несуществующего номера заказа
UPDATE RentalOrderView
SET discount = 15
WHERE rental_num = 99999;
