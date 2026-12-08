-- MarketPlace: учебная база для оптимизации запросов PostgreSQL.
-- Сначала создайте пустую БД marketplace (CREATE DATABASE marketplace;),
-- затем подключитесь к ней и выполните этот файл целиком.
-- Не выполняйте в рабочей базе. Скрипт не удаляет существующие таблицы.
-- По умолчанию: 4 620 000 строк. Для слабого ПК замените 1500000 на 500000.

BEGIN;
SET LOCAL search_path TO public;
SELECT setseed(0.42);

CREATE TEMP TABLE lab_config (order_count integer NOT NULL) ON COMMIT DROP;
INSERT INTO lab_config VALUES (1500000);

CREATE TABLE customers (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name varchar(100) NOT NULL,
    email varchar(120) NOT NULL,
    city varchar(50) NOT NULL,
    registered_at date NOT NULL
);

CREATE TABLE products (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name varchar(100) NOT NULL,
    category varchar(40) NOT NULL,
    price numeric(10,2) NOT NULL CHECK (price > 0),
    stock integer NOT NULL CHECK (stock >= 0)
);

CREATE TABLE orders (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES customers(id),
    order_code varchar(24) NOT NULL,
    status varchar(20) NOT NULL CHECK (status IN
        ('delivered', 'shipped', 'cancelled', 'processing', 'pending', 'payment_review')),
    created_at timestamp NOT NULL,
    delivery_address varchar(150) NOT NULL
);

CREATE TABLE order_items (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id integer NOT NULL REFERENCES orders(id),
    product_id integer NOT NULL REFERENCES products(id),
    quantity smallint NOT NULL CHECK (quantity BETWEEN 1 AND 5),
    unit_price numeric(10,2) NOT NULL CHECK (unit_price > 0)
);

INSERT INTO customers (full_name, email, city, registered_at)
SELECT
    (ARRAY['Александр','Мария','Иван','Анна','Дмитрий','Елена',
           'Сергей','Ольга','Артём','Наталья'])[1 + g % 10]
    || ' ' || (ARRAY['Иванов','Петров','Смирнов','Кузнецов',
                     'Попов','Соколов','Волков','Морозов'])[1 + (g / 10) % 8]
    || ' ' || g,
    'customer' || g || '@example.test',
    (ARRAY['Москва','Санкт-Петербург','Казань','Ставрополь',
           'Краснодар','Ростов-на-Дону','Екатеринбург','Новосибирск'])[1 + g % 8],
    DATE '2018-01-01' + (random() * 1825)::integer
FROM generate_series(1, 100000) AS s(g);

INSERT INTO products (name, category, price, stock)
SELECT
    (ARRAY['Смартфон','Ноутбук','Монитор','Клавиатура','Наушники',
           'Рюкзак','Книга','Лампа','Кроссовки','Часы'])[1 + g % 10]
    || ' — модель ' || g,
    (ARRAY['Электроника','Компьютеры','Компьютеры','Аксессуары','Аксессуары',
           'Одежда','Книги','Дом','Спорт','Аксессуары'])[1 + g % 10],
    (100 + (g % 5000) * 2.37)::numeric(10,2),
    floor(random() * 501)::integer
FROM generate_series(1, 20000) AS s(g);

INSERT INTO orders (customer_id, order_code, status, created_at, delivery_address)
SELECT
    1 + floor(random() * 100000)::integer,
    'ORD-' || lpad(g::text, 8, '0'),
    CASE
        WHEN g % 1000 < 800 THEN 'delivered'
        WHEN g % 1000 < 900 THEN 'shipped'
        WHEN g % 1000 < 950 THEN 'cancelled'
        WHEN g % 1000 < 990 THEN 'processing'
        WHEN g % 1000 < 999 THEN 'pending'
        ELSE 'payment_review'
    END,
    TIMESTAMP '2023-01-01' + random() * INTERVAL '1461 days',
    'ул. ' || (ARRAY['Ленина','Мира','Садовая','Пушкина',
                      'Центральная','Молодёжная'])[1 + g % 6]
    || ', д. ' || (1 + g % 200) || ', кв. ' || (1 + g % 300)
FROM generate_series(1, (SELECT order_count FROM lab_config)) AS s(g);

-- Две позиции на заказ. Цены позиций являются историческими ценами продажи.
INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT
    o.id,
    1 + floor(random() * 20000)::integer,
    (1 + floor(random() * 5))::smallint,
    (100 + floor(random() * 1200000) / 100)::numeric(10,2)
FROM orders AS o
CROSS JOIN generate_series(1, 2) AS n(item_no);

COMMIT;

-- Обновление статистики планировщика после массовой загрузки.
ANALYZE public.customers;
ANALYZE public.products;
ANALYZE public.orders;
ANALYZE public.order_items;

-- Проверка количества записей.
SELECT 'customers' AS table_name, count(*) AS row_count FROM public.customers
UNION ALL SELECT 'products', count(*) FROM public.products
UNION ALL SELECT 'orders', count(*) FROM public.orders
UNION ALL SELECT 'order_items', count(*) FROM public.order_items;

SELECT status, count(*) AS row_count
FROM public.orders GROUP BY status ORDER BY row_count DESC;

SELECT tablename, indexname, indexdef
FROM pg_indexes WHERE schemaname = 'public'
AND tablename IN ('customers','products','orders','order_items')
ORDER BY tablename, indexname;

SELECT pg_size_pretty(pg_database_size(current_database())) AS database_size;
