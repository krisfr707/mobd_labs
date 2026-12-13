-- Задание 1. Добавление и заполнение JSONB
ALTER TABLE products ADD COLUMN IF NOT EXISTS attributes JSONB;

UPDATE products AS p
SET attributes = CASE
    WHEN c.id IN (1, 6, 11) THEN jsonb_build_object(
        'specs', jsonb_build_object(
            'screen_inches', round((random() * 5 + 4)::numeric, 1),
            'memory_gb', (ARRAY[32, 64, 128, 256, 512])[floor(random() * 5)::int + 1]
        ),
        'color', (ARRAY['black', 'white', 'silver', 'blue'])[floor(random() * 4)::int + 1]
    )

    WHEN c.id IN (2, 7, 12) THEN jsonb_build_object(
        'size', (ARRAY['S', 'M', 'L', 'XL'])[floor(random() * 4)::int + 1],
        'color', (ARRAY['black', 'white', 'blue', 'red'])[floor(random() * 4)::int + 1],
        'material', (ARRAY['cotton', 'polyester', 'wool'])[floor(random() * 3)::int + 1]
    )

    WHEN c.id IN (3, 8, 13) THEN jsonb_build_object(
        'pages', floor(random() * 400 + 100)::int,
        'cover', (ARRAY['hard', 'soft'])[floor(random() * 2)::int + 1]
    )

    WHEN c.id IN (4, 9, 14) THEN jsonb_build_object(
        'material', (ARRAY['wood', 'plastic', 'metal', 'glass'])[floor(random() * 4)::int + 1],
        'weight_kg', round((random() * 5 + 0.5)::numeric, 2)
    )

    WHEN c.id IN (5, 10, 15) THEN jsonb_build_object(
        'weight_kg', round((random() * 2 + 0.2)::numeric, 2),
        'color', (ARRAY['black', 'white', 'blue', 'red'])[floor(random() * 4)::int + 1]
    )
END
FROM categories AS c
WHERE c.id = p.category_id;

-- Проверка заполнения
SELECT id AS "Номер товара",
       title AS "Товар",
       category_id AS "Категория",
       attributes AS "Характеристики"
FROM products
ORDER BY id;


-- Задание 2. Извлечение поля через ->
SELECT title AS "Товар", attributes -> 'color' AS "Цвет"
FROM products
WHERE attributes IS NOT NULL
LIMIT 10;

-- Извлечение поля через ->>
SELECT title AS "Товар", attributes ->> 'color' AS "Цвет"
FROM products
WHERE attributes IS NOT NULL
LIMIT 10;

-- Фильтрация товаров по характеристикам через @>
SELECT title AS "Товар", attributes AS "Характеристики"
FROM products
WHERE attributes @> '{"color": "red"}'
LIMIT 10;


-- Задание 3. Анализ поиска товаров по категории и цене
EXPLAIN ANALYZE
SELECT p.title AS "Название товара", p.price AS "Цена"
FROM products AS p
WHERE p.category_id = 5 AND p.price < 3000;

-- Анализ расчёта выручки продавцов
EXPLAIN ANALYZE
SELECT s.store_name AS "Название магазина", SUM(oi.quantity * oi.unit_price) AS "Выручка"
FROM sellers AS s
JOIN products AS p ON s.id = p.seller_id
JOIN order_items AS oi ON p.id = oi.product_id
GROUP BY s.id, s.store_name
ORDER BY "Выручка" DESC;

-- Анализ поиска заказов определённой даты
EXPLAIN ANALYZE
SELECT o.id AS "Номер заказа", o.created_at AS "Дата создания"
FROM orders AS o
WHERE o.created_at >= DATE '2026-05-16' AND o.created_at < DATE '2026-05-17';


-- Задание 4. Создание B-tree-индексов
CREATE INDEX IF NOT EXISTS idx_products_category_price
ON products (category_id, price);

CREATE INDEX IF NOT EXISTS idx_orders_created_at
ON orders (created_at);

ANALYZE products;
ANALYZE orders;

-- Повторный анализ поиска товаров по категории и цене
EXPLAIN ANALYZE
SELECT p.title AS "Название товара", p.price AS "Цена"
FROM products AS p
WHERE p.category_id = 5 AND p.price < 3000;

-- Повторный анализ расчёта выручки продавцов
EXPLAIN ANALYZE
SELECT s.store_name AS "Название магазина", SUM(oi.quantity * oi.unit_price) AS "Выручка"
FROM sellers AS s
JOIN products AS p ON s.id = p.seller_id
JOIN order_items AS oi ON p.id = oi.product_id
GROUP BY s.id, s.store_name
ORDER BY "Выручка" DESC;

-- Повторный анализ поиска заказов определённой даты
EXPLAIN ANALYZE
SELECT o.id AS "Номер заказа", o.created_at AS "Дата создания"
FROM orders AS o
WHERE o.created_at >= DATE '2026-05-16' AND o.created_at < DATE '2026-05-17';


-- Задание 5. Создание GIN-индекса для JSONB
CREATE INDEX IF NOT EXISTS idx_products_attributes ON products USING GIN (attributes);
ANALYZE products;

-- Повторный анализ поиска по JSONB
EXPLAIN ANALYZE 
SELECT p.title AS "Название товара" 
FROM products AS p 
WHERE p.attributes @> '{"color": "black"}';

-- Анализ поиска по нескольким характеристикам JSONB
EXPLAIN ANALYZE 
SELECT title AS "Название товара" 
FROM products
WHERE attributes @> '{"color": "black", "size": "L"}';


-- Задание 6. Сравнение скорости массовой вставки данных
DROP TABLE IF EXISTS perf_no_index;
DROP TABLE IF EXISTS perf_with_index;

-- Создание таблицы без дополнительных индексов
CREATE TABLE perf_no_index (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id BIGINT NOT NULL,
    seller_id BIGINT NOT NULL,
    title TEXT NOT NULL,
    price NUMERIC(12,2) NOT NULL
);

-- Создание таблицы с дополнительными индексами
CREATE TABLE perf_with_index (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_id BIGINT NOT NULL,
    seller_id BIGINT NOT NULL,
    title TEXT NOT NULL,
    price NUMERIC(12,2) NOT NULL
);

-- Создание пяти дополнительных индексов
CREATE INDEX idx_perf_category ON perf_with_index(category_id);
CREATE INDEX idx_perf_seller ON perf_with_index(seller_id);
CREATE INDEX idx_perf_price ON perf_with_index(price);
CREATE INDEX idx_perf_cat_price ON perf_with_index(category_id, price);
CREATE INDEX idx_perf_title ON perf_with_index(title);

-- Вставка без дополнительных индексов
INSERT INTO perf_no_index (category_id, seller_id, title, price)
SELECT
    (floor(random() * 20) + 1)::bigint,
    (floor(random() * 30) + 1)::bigint,
    'Товар №' || g,
    (random() * 49000 + 100)::numeric(12,2)
FROM generate_series(1, 50000) AS g;

-- Массовая вставка с пятью дополнительными индексами
INSERT INTO perf_with_index (category_id, seller_id, title, price)
SELECT
    (floor(random() * 20) + 1)::bigint,
    (floor(random() * 30) + 1)::bigint,
    'Товар №' || g,
    (random() * 49000 + 100)::numeric(12,2)
FROM generate_series(1, 50000) AS g;

-- Проверка количества добавленных записей
SELECT 'Без дополнительных индексов' AS "Тип таблицы", COUNT(*) AS "Количество записей" FROM perf_no_index
UNION ALL

SELECT 'С пятью дополнительными индексами', COUNT(*) FROM perf_with_index;