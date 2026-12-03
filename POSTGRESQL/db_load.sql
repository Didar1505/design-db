-- Wrap in a transaction for faster bulk insertion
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

-- 1. Generate 10,000 Products
INSERT INTO products (name, category, price, stock, active)
SELECT 
    'Product ' || i,
    (ARRAY['Electronics', 'Clothing', 'Home & Garden', 'Books', 'Sports', 'Toys', 'Automotive'])[floor(random() * 7 + 1)],
    round((random() * 995 + 5)::numeric, 2), -- Price between 5.00 and 1000.00
    floor(random() * 500)::int,              -- Stock between 0 and 499
    (random() > 0.1)                         -- ~90% active, ~10% inactive
FROM generate_series(1, 10000) AS i;

-- 2. Generate 200,000 Customers
INSERT INTO customers (full_name, email, bonus_points)
SELECT 
    (ARRAY['Alex', 'Maria', 'John', 'Elena', 'Dmitry', 'Sarah', 'Michael', 'Anna', 'David', 'Olga'])[floor(random() * 10 + 1)] || ' ' ||
    (ARRAY['Smith', 'Ivanov', 'Johnson', 'Petrov', 'Williams', 'Smirnov', 'Brown', 'Kuznetsov', 'Jones', 'Popov'])[floor(random() * 10 + 1)],
    'user_' || i || '@example.com',          -- Guaranteed unique email
    floor(random() * 10000)::int             -- Bonus points between 0 and 9999
FROM generate_series(1, 200000) AS i;

-- 3. Generate 2,000,000 Sales
-- Using a CTE first to calculate unit_price and quantity so 'total' matches accurately
WITH raw_sales AS (
    SELECT 
        floor(random() * 10000 + 1)::int AS product_id,
        floor(random() * 200000 + 1)::int AS customer_id,
        floor(random() * 10 + 1)::int AS quantity,
        round((random() * 995 + 5)::numeric, 2) AS unit_price,
        (ARRAY['new', 'paid', 'paid', 'paid', 'cancelled'])[floor(random() * 5 + 1)] AS status, -- Weighted toward 'paid'
        TIMESTAMP '2022-01-01 00:00:00' + random() * (TIMESTAMP '2026-12-01 23:59:59' - TIMESTAMP '2022-01-01 00:00:00') AS sold_at
    FROM generate_series(1, 2000000)
)
INSERT INTO sales (product_id, customer_id, quantity, unit_price, total, status, sold_at)
SELECT 
    product_id,
    customer_id,
    quantity,
    unit_price,
    round((quantity * unit_price)::numeric, 2) AS total,
    status,
    sold_at
FROM raw_sales;

COMMIT;

-- 4. Update table statistics so the PostgreSQL Query Planner has accurate row counts
ANALYZE products;
ANALYZE customers;
ANALYZE sales;

-- print the table properties
SELECT 
    relname AS table_name,
    relpages AS estimated_pages,
    pg_relation_size(oid) / 8192 AS exact_pages,
    pg_size_pretty(pg_relation_size(oid)) AS table_only_size,
    pg_size_pretty(pg_indexes_size(oid)) AS indexes_size,
    pg_size_pretty(pg_total_relation_size(oid)) AS total_size
FROM pg_class
WHERE relname IN ('products', 'customers', 'sales')
ORDER BY pg_total_relation_size(oid) DESC;

