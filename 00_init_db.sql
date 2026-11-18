DROP TABLE IF EXISTS point_item CASCADE;
DROP VIEW IF EXISTS v_rental_details CASCADE;
DROP TABLE IF EXISTS rental CASCADE;
DROP TABLE IF EXISTS item CASCADE;
DROP TABLE IF EXISTS rental_point CASCADE;
DROP TABLE IF EXISTS customer CASCADE;

-- 1. Таблица Заказчик
CREATE TABLE customer (
    customer_id INT PRIMARY KEY,
    surname VARCHAR(50) NOT NULL,
    district VARCHAR(50) NOT NULL,
    discount NUMERIC(5, 2) NOT NULL DEFAULT 0 CHECK (discount >= 0 AND discount <= 100)
);

-- 2. Таблица Пункт проката
CREATE TABLE rental_point (
    point_id INT PRIMARY KEY,
    point_num VARCHAR(10) NOT NULL UNIQUE,
    location VARCHAR(50) NOT NULL,
    commission NUMERIC(5, 2) NOT NULL DEFAULT 0 CHECK (commission >= 0 AND commission <= 100)
);

-- 3. Таблица Вещи
CREATE TABLE item (
    item_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    warehouse VARCHAR(50) NOT NULL,
    quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
    weekly_price NUMERIC(10, 2) NOT NULL CHECK (weekly_price >= 0)
);

-- 4. Таблица Прокат
CREATE TABLE rental (
    rental_num INT PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customer(customer_id) ON DELETE RESTRICT,
    rental_date VARCHAR(20) NOT NULL,
    point_id INT NOT NULL REFERENCES rental_point(point_id) ON DELETE RESTRICT,
    item_id INT NOT NULL REFERENCES item(item_id) ON DELETE RESTRICT,
    rent_period INT NOT NULL CHECK (rent_period > 0),
    total_sum NUMERIC(12, 2) NOT NULL CHECK (total_sum >= 0)
);

INSERT INTO customer (customer_id, surname, district, discount) VALUES
(1, 'Жалнин', 'Приокский', 2),
(2, 'Семенов', 'Советский', 6),
(3, 'Кожаков', 'Ленинский', 0),
(4, 'Шерстнев', 'Автозаводский', 0),
(5, 'Козлов', 'Нижегородский', 4);

INSERT INTO rental_point (point_id, point_num, location, commission) VALUES
(1, 'N23', 'Нижегородский', 4),
(2, 'N16', 'Советский', 5),
(3, 'N8',  'Сормовский', 7),
(4, 'N21', 'Приокский', 3),
(5, 'N12', 'Нижегородский', 2),
(6, 'N6',  'Канавинский', 5);

INSERT INTO item (item_id, name, warehouse, quantity, weekly_price) VALUES
(1, 'Телевизор', 'Нижегородский', 7, 10000),
(2, 'Часы напольные', 'Советский', 6, 5000),
(3, 'Радиоприемник', 'Нижегородский', 10, 7000),
(4, 'Часы настенные', 'Приокский', 20, 3000),
(5, 'Холодильник', 'Сормовский', 6, 12000),
(6, 'Утюг', 'Нижегородский', 30, 2000),
(7, 'Весы детские', 'Нижегородский', 15, 1500);

INSERT INTO rental (rental_num, customer_id, rental_date, point_id, item_id, rent_period, total_sum) VALUES
(10005, 2, 'Январь',  3, 3, 4,  28000),
(10006, 3, 'Январь',  3, 7, 1,  1500),
(10007, 4, 'Январь',  2, 6, 8,  16000),
(10008, 3, 'Февраль', 2, 5, 4,  48000),
(10009, 4, 'Февраль', 1, 1, 4,  40000),
(10010, 5, 'Март',    3, 6, 4,  8000),
(10011, 5, 'Март',    6, 3, 8,  56000),
(10012, 1, 'Апрель',  3, 3, 8,  56000),
(10013, 4, 'Апрель',  4, 2, 2,  10000),
(10014, 2, 'Май',     5, 7, 2,  3000),
(10015, 4, 'Май',     6, 4, 1,  3000),
(10016, 4, 'Май',     2, 1, 11, 110000),
(10017, 3, 'Июнь',    1, 1, 1,  10000),
(10018, 5, 'Июль',    1, 7, 1,  1500),
(10019, 3, 'Август',  3, 2, 4,  20000),
(10020, 4, 'Август',  5, 2, 4,  20000),
(10021, 1, 'Август',  3, 1, 2,  20000);
