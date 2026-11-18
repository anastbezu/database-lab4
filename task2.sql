-- Задание 2
-- Добавить таблицу, содержащую списки вещей каждого из прокатных пунктов.
-- При вводе операции проверять, есть ли выдаваемая вещь в данном пункте.

DROP TABLE IF EXISTS point_item CASCADE;

CREATE TABLE point_item (
    point_id INT NOT NULL REFERENCES rental_point(point_id) ON DELETE CASCADE,
    item_id  INT NOT NULL REFERENCES item(item_id) ON DELETE CASCADE,
    PRIMARY KEY (point_id, item_id)
);

INSERT INTO point_item (point_id, item_id)
SELECT DISTINCT point_id, item_id
FROM rental
ORDER BY point_id, item_id;

SELECT p.point_id, p.point_num, i.item_id, i.name
FROM point_item pi
JOIN rental_point p ON (pi.point_id = p.point_id)
JOIN item i ON (pi.item_id = i.item_id)
ORDER BY p.point_id, i.item_id;

CREATE OR REPLACE FUNCTION checkItemInPoint ( )
RETURNS TRIGGER
AS $$
BEGIN
    IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
        PERFORM *
        FROM point_item
        WHERE point_id = NEW.point_id
          AND item_id = NEW.item_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Операция отклонена: вещь с id = % отсутствует в пункте проката с id = %',
                            NEW.item_id, NEW.point_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS checkItemInPointTrigger ON rental;

CREATE TRIGGER checkItemInPointTrigger
BEFORE INSERT OR UPDATE ON rental
FOR EACH ROW EXECUTE FUNCTION checkItemInPoint();

DELETE FROM rental WHERE rental_num IN (10022, 10023);

-- В пункте 1 (N23) ЕСТЬ вещь 1 (Телевизор) -> вставка пройдёт успешно
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10022, 1, 'Сентябрь', 1, 1, 2, 20000);

SELECT * FROM rental WHERE rental_num = 10022;

-- В пункте 1 (N23) нет вещи 5 (Холодильник) -> триггер заблокирует вставку
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10023, 1, 'Сентябрь', 1, 5, 2, 24000);

-- Убеждаемся, что строка 10023 не попала в таблицу
SELECT * FROM rental WHERE rental_num = 10023;
