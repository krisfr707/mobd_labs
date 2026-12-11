-- Задание 1. Рейтинг товаров по цене внутри категории
SELECT
    c.name AS "Категория",
    p.title AS "Товар",
    p.price AS "Цена",
    ROW_NUMBER() OVER w AS "Номер строки",
    RANK() OVER w AS "Ранг",
    DENSE_RANK() OVER w AS "Плотный ранг"
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
WINDOW w AS (PARTITION BY p.category_id ORDER BY p.price DESC)
ORDER BY c.name, p.price DESC
LIMIT 20;


-- Задание 2. 3 самых дорогих товара в каждой категории
WITH ranked AS (
    SELECT
        c.name AS "Категория",
        p.title AS "Товар",
        p.price AS "Цена",
        ROW_NUMBER() OVER (PARTITION BY p.category_id ORDER BY p.price DESC) AS rn
    FROM products AS p
    JOIN categories AS c ON c.id = p.category_id
)
SELECT "Категория", "Товар", "Цена", rn AS "Номер"
FROM ranked
WHERE rn <= 3
ORDER BY "Категория", "Номер";


-- Задание 3. Нарастающий итог выручки по дням
WITH daily AS (
    SELECT
        o.created_at::date AS "Дата",
        SUM(oi.quantity * oi.unit_price) AS "Выручка за день"
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.id
    GROUP BY o.created_at::date
)
SELECT
    "Дата",
    "Выручка за день",
    SUM("Выручка за день") OVER (ORDER BY "Дата") AS "Накопительная выручка"
FROM daily
ORDER BY "Дата"
LIMIT 15;


-- Задание 4. Доля выручки каждого продавца в выручке его категории
WITH seller_cat_rev AS (
    SELECT
        p.seller_id,
        p.category_id,
        SUM(oi.quantity * oi.unit_price) AS revenue
    FROM products AS p
    JOIN order_items AS oi ON oi.product_id = p.id
    GROUP BY p.seller_id, p.category_id
)
SELECT
    s.store_name AS "Продавец",
    c.name AS "Категория",
    r.revenue AS "Выручка продавца",
    SUM(r.revenue) OVER (PARTITION BY r.category_id) AS "Выручка категории",
    ROUND(
        100.0 * r.revenue / NULLIF(SUM(r.revenue) OVER (PARTITION BY r.category_id), 0),
        2
    ) AS "Доля выручки, %"
FROM seller_cat_rev AS r
JOIN sellers AS s ON s.id = r.seller_id
JOIN categories AS c ON c.id = r.category_id
ORDER BY "Категория", "Выручка продавца" DESC
LIMIT 20;


-- Задание 5. Сравнение выручки текущего дня с предыдущим
WITH daily AS (
    SELECT
        o.created_at::date AS "Дата",
        SUM(oi.quantity * oi.unit_price) AS "Выручка"
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.id
    GROUP BY o.created_at::date
)
SELECT
    "Дата",
    "Выручка",
    LAG("Выручка") OVER (ORDER BY "Дата") AS "Выручка за предыдущий день",
    LEAD("Выручка") OVER (ORDER BY "Дата") AS "Выручка за следующий день",
    "Выручка" - LAG("Выручка") OVER (ORDER BY "Дата") AS "Изменение выручки"
FROM daily
ORDER BY "Дата"
LIMIT 15;


-- Задание 6. Средняя цена товара по категории

-- 6.1 оконная функция
SELECT
    c.name AS "Категория",
    p.title AS "Товар",
    p.price AS "Цена",
    ROUND(AVG(p.price) OVER (PARTITION BY p.category_id), 2) AS "Средняя цена категории"
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
ORDER BY "Категория", "Цена" DESC
LIMIT 15;

-- 6.2 обычная группировка
SELECT
    c.name AS "Категория",
    ROUND(AVG(p.price), 2) AS "Средняя цена"
FROM products AS p
JOIN categories AS c ON c.id = p.category_id
GROUP BY c.id, c.name
ORDER BY "Категория";