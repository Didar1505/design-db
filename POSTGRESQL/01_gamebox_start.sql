BEGIN;

CREATE TABLE products (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    category VARCHAR(50) NOT NULL,
    price NUMERIC(10, 2) NOT NULL CHECK (price > 0),
    stock INTEGER NOT NULL CHECK (stock >= 0),
    active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE customers (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    bonus_points INTEGER NOT NULL DEFAULT 0 CHECK (bonus_points >= 0)
);

CREATE TABLE sales (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES products(id),
    customer_id INTEGER NOT NULL REFERENCES customers(id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    total NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (total >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'paid', 'cancelled')),
    sold_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE sale_audit (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_id INTEGER REFERENCES sales(id) ON DELETE SET NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO products (name, category, price, stock) VALUES
    ('Шахматы',    'Стратегические', 1200.00, 15),
    ('Монополия',  'Экономические',  2500.00, 8),
    ('Уно',        'Карточные',       500.00, 30),
    ('Дженга',     'Семейные',        900.00, 12),
    ('Мафия',      'Карточные',       700.00, 20),
    ('Каркассон',  'Стратегические', 2800.00, 6),
    ('Пазл',       'Семейные',       1500.00, 3),
    ('Лото',       'Семейные',        600.00, 25);

INSERT INTO customers (full_name, email, bonus_points) VALUES
    ('Анна Иванова',    'anna@example.test',   120),
    ('Борис Петров',   'boris@example.test',   50),
    ('Вера Смирнова',  'vera@example.test',     0),
    ('Глеб Орлов',     'gleb@example.test',    200),
    ('Дарья Ким',      'daria@example.test',   10);

-- Остатки товаров отражают текущее состояние склада после прошлых продаж.
INSERT INTO sales
    (product_id, customer_id, quantity, unit_price, total, status, sold_at)
VALUES
    (1, 1, 1, 1200.00, 1200.00, 'paid',      '2026-11-01 10:00:00'),
    (2, 2, 1, 2500.00, 2500.00, 'paid',      '2026-11-02 11:00:00'),
    (3, 1, 2,  500.00, 1000.00, 'paid',      '2026-11-03 12:00:00'),
    (7, 3, 1, 1500.00, 1500.00, 'new',       '2026-11-04 13:00:00'),
    (4, 4, 1,  900.00,  900.00, 'paid',      '2026-11-05 14:00:00'),
    (5, 5, 3,  700.00, 2100.00, 'cancelled', '2026-11-06 15:00:00'),
    (6, 2, 1, 2800.00, 2800.00, 'paid',      '2026-11-07 16:00:00'),
    (3, 3, 1,  500.00,  500.00, 'new',       '2026-11-08 17:00:00');

COMMIT;

-- Проверка после загрузки:
SELECT 'products' AS table_name, COUNT(*) AS row_count FROM products
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'sales', COUNT(*) FROM sales
UNION ALL
SELECT 'sale_audit', COUNT(*) FROM sale_audit;
