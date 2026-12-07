# Отчет по лабораторной работе №4
**Среда реализации:** PostgreSQL  

Используются 4 базовые таблицы из лабораторной работы №3:
1. **`customer`** (`customer_id`, `surname`, `district`, `discount`)
2. **`rental_point`** (`point_id`, `point_num`, `location`, `commission`)
3. **`item`** (`item_id`, `name`, `warehouse`, `quantity`, `weekly_price`)
4. **`rental`** (`rental_num`, `customer_id`, `rental_date`, `point_id`, `item_id`, `rent_period`, `total_sum`, `commission_sum`)

В рамках задания 2 добавляется таблица **`point_item`** (`point_id`, `item_id`)

## Задание 1

Реализовать хранимую процедуру, возвращающую текстовую строку, содержащую информацию о заказчике (фамилия, район проживания, дата, сумма и название последнего использованного пункта проката). Обработать ситуацию, когда никогда не пользовался прокатными пунктами.

```sql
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
```

### Примеры применения и результаты

```sql
INSERT INTO customer (customer_id, surname, district, discount)
VALUES (6, 'Иванов', 'Канавинский', 5)
ON CONFLICT (customer_id) DO NOTHING;
```

**Случай 1. Заказчик существует и пользовался прокатными пунктами:**
```sql
SELECT * FROM getCustomerInfo('Шерстнев');
```
![Задание 1 — случай 1: активный заказчик](screenshots/task1_case1_active.png)

**Случай 2. Заказчик существует, но никогда не пользовался прокатными пунктами:**
```sql
SELECT * FROM getCustomerInfo('Иванов');
```
![Задание 1 — случай 2: заказчик без прокатов](screenshots/task1_case2_no_rentals.png)

**Случай 3. Заказчик отсутствует в базе данных:**
```sql
SELECT * FROM getCustomerInfo('Петров');
```
![Задание 1 — случай 3: заказчик не найден](screenshots/task1_case3_not_found.png)


## Задание 2

Добавить таблицу, содержащую списки вещей каждого из прокатных пунктов. При вводе операции проверять, есть ли выдаваемая вещь в данном пункте.

#### 1. Создание и заполнение таблицы
```sql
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
```

#### 2. Создание триггерной функции и триггера

```sql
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
            RAISE EXCEPTION 'Операция отклонена: вещь с id = % отсутствует в пункте проката с id = %', NEW.item_id, NEW.point_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS checkItemInPointTrigger ON rental;

CREATE TRIGGER checkItemInPointTrigger
BEFORE INSERT OR UPDATE ON rental
FOR EACH ROW EXECUTE FUNCTION checkItemInPoint();
```

### Примеры применения и результаты

**Содержимое созданной таблицы:**
```sql
SELECT p.point_id, p.point_num, i.item_id, i.name
FROM point_item pi
JOIN rental_point p ON (pi.point_id = p.point_id)
JOIN item i ON (pi.item_id = i.item_id)
ORDER BY p.point_id, i.item_id;
```
![Таблица point_item](screenshots/task2_point_item_table.png)

**Случай 1. Выдаваемая вещь есть в данном пункте проката:**  
```sql
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10022, 1, 'Сентябрь', 1, 1, 2, 20000);

SELECT * FROM rental WHERE rental_num = 10022;
```
![Задание 2 — случай 1: успешная вставка (часть 1)](screenshots/task2_case1_success_part1.png)
![Задание 2 — случай 1: успешная вставка (часть 2)](screenshots/task2_case1_success_part2.png)

**Случай 2. Выдаваемая вещь отсутствует в данном пункте проката:**  
```sql
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10023, 1, 'Сентябрь', 1, 5, 2, 24000);
```
![Задание 2 — случай 2: ошибка триггера](screenshots/task2_case2_error.png)

**Проверка, что отклонённая запись 10023 не попала в таблицу:**
```sql
SELECT * FROM rental WHERE rental_num = 10023;
```
![Задание 2 — случай 2: проверка отсутствия записи](screenshots/task2_case2_empty_check.png)


## Задание 3

Реализовать триггер такой, что при вводе строки в таблице прокат, если сумма не указана, то она вычисляется.

```sql
ALTER TABLE rental ALTER COLUMN total_sum DROP NOT NULL;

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
```

### Примеры применения и результаты

**Случай 1. Сумма не указана, клиент со скидкой 2%:**  
```sql
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period)
VALUES (10024, 1, 'Сентябрь', 1, 1, 2);
```

**Случай 2. Сумма явно передана как NULL, клиент со скидкой 0%:**  
```sql
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10025, 4, 'Сентябрь', 1, 1, 3, NULL);
```

**Случай 3. Сумма указана вручную (15000) — триггер не перезаписывает введённое значение:**  
```sql
INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum)
VALUES (10026, 4, 'Сентябрь', 1, 1, 3, 15000);
```

**Проверка всех трёх записей:**
```sql
SELECT * FROM rental WHERE rental_num IN (10024, 10025, 10026) ORDER BY rental_num;
```
![Задание 3 — результаты всех трёх случаев (часть 1)](screenshots/task3_results_part1.png)
![Задание 3 — результаты всех трёх случаев (часть 2)](screenshots/task3_results_part2.png)


## Задание 4

Создать представление (view), содержащее поля: номер заказа, имя клиента, скидка, название вещи, срок, стоимость. Обеспечить возможность изменения предоставленной скидки. При этом должна быть пересчитана стоимость заказа.

#### 1. Создание представления
```sql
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
```

#### 2. Создание триггерной функции и триггера 
```sql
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
            RAISE EXCEPTION 'Некорректный размер скидки: %. Скидка должна быть от 0 до 100%%', NEW.discount;
        END IF;

        IF NEW.discount IS NOT DISTINCT FROM OLD.discount THEN
            IF NEW.rental_num IS DISTINCT FROM OLD.rental_num
               OR NEW.customer_name IS DISTINCT FROM OLD.customer_name
               OR NEW.item_name IS DISTINCT FROM OLD.item_name
               OR NEW.rent_period IS DISTINCT FROM OLD.rent_period
               OR NEW.total_sum IS DISTINCT FROM OLD.total_sum THEN
                RAISE EXCEPTION 'Значение скидки не указано в запросе UPDATE (через представление можно изменять только скидку)';
            ELSE
                RAISE EXCEPTION 'Скидка не изменилась: новое значение (%) совпадает с текущим', NEW.discount;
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
            v_weekly_price * OLD.rent_period * (1 - NEW.discount / 100.0), 2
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
```

### Примеры применения и результаты

**Общий вид созданного представления:**
```sql
SELECT * FROM RentalOrderView ORDER BY rental_num;
```
![Представление RentalOrderView](screenshots/task4_view_all.png)

**Исходное состояние заказа 10012:**
```sql
SELECT * FROM RentalOrderView WHERE rental_num = 10012;
```
![Задание 4 — до изменений](screenshots/task4_before.png)

**Случай 1. Изменение скидки на 10%:**
```sql
UPDATE RentalOrderView SET discount = 10 WHERE rental_num = 10012;
SELECT * FROM RentalOrderView WHERE rental_num = 10012;
```
![Задание 4 — случай 1: скидка 10%](screenshots/task4_case1_discount10.png)

**Случай 2. Обнуление скидки до 0%:**
```sql
UPDATE RentalOrderView SET discount = 0 WHERE rental_num = 10012;
SELECT * FROM RentalOrderView WHERE rental_num = 10012;
```
![Задание 4 — случай 2: скидка 0%](screenshots/task4_case2_discount0.png)

**Случай 3. Попытка установить некорректную скидку:**
```sql
UPDATE RentalOrderView SET discount = 150 WHERE rental_num = 10012;
```
![Задание 4 — случай 3: некорректная скидка](screenshots/task4_case3_invalid_discount.png)

**Случай 4. Попытка установить ту же самую скидку:**
```sql
UPDATE RentalOrderView SET discount = 0 WHERE rental_num = 10012;
```

**Случай 5. В запросе UPDATE не указано значение скидки (передан NULL или изменяется другое поле):**
```sql
UPDATE RentalOrderView SET discount = NULL WHERE rental_num = 10012;
UPDATE RentalOrderView SET rent_period = 5 WHERE rental_num = 10012;
```