DROP TABLE IF EXISTS ch.marts.mart_product;
DROP TABLE IF EXISTS ch.marts.mart_customer;
DROP TABLE IF EXISTS ch.marts.mart_time;
DROP TABLE IF EXISTS ch.marts.mart_store;
DROP TABLE IF EXISTS ch.marts.mart_supplier;
DROP TABLE IF EXISTS ch.marts.mart_quality;
CREATE SCHEMA IF NOT EXISTS ch.marts;

CREATE TABLE ch.marts.mart_product (
    section      varchar,
    place        bigint,
    product_key  bigint,
    product_name varchar,
    brand        varchar,
    category     varchar,
    units_sold   bigint,
    orders       bigint,
    revenue      decimal(14,2),
    avg_rating   double,
    reviews      bigint
);

INSERT INTO ch.marts.mart_product
    (section, place, product_key, product_name, brand, category, units_sold, orders, revenue)
SELECT 'top10_products',
       row_number() OVER (ORDER BY sum(f.quantity) DESC, sum(f.total_price) DESC),
       p.product_key, p.product_name, p.brand, p.category,
       sum(f.quantity), count(*), sum(f.total_price)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_product p ON p.product_key = f.product_key
GROUP BY p.product_key, p.product_name, p.brand, p.category
ORDER BY sum(f.quantity) DESC, sum(f.total_price) DESC
LIMIT 10;

INSERT INTO ch.marts.mart_product (section, category, units_sold, orders, revenue)
SELECT 'revenue_by_category', p.category,
       sum(f.quantity), count(*), sum(f.total_price)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_product p ON p.product_key = f.product_key
GROUP BY p.category;

INSERT INTO ch.marts.mart_product
    (section, product_key, product_name, brand, category, avg_rating, reviews)
SELECT 'rating_reviews', product_key, product_name, brand, category, avg_rating, reviews
FROM ch.dwh.dim_product;

CREATE TABLE ch.marts.mart_customer (
    section       varchar,
    place         bigint,
    customer_key  bigint,
    customer_name varchar,
    email         varchar,
    country       varchar,
    customers     bigint,
    orders        bigint,
    revenue       decimal(14,2),
    avg_check     decimal(14,2)
);

INSERT INTO ch.marts.mart_customer
    (section, place, customer_key, customer_name, email, country, orders, revenue, avg_check)
SELECT 'top10_customers',
       row_number() OVER (ORDER BY sum(f.total_price) DESC),
       c.customer_key, c.first_name || ' ' || c.last_name, c.email, c.country,
       count(*), sum(f.total_price), round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_customer c ON c.customer_key = f.customer_key
GROUP BY c.customer_key, c.first_name, c.last_name, c.email, c.country
ORDER BY sum(f.total_price) DESC
LIMIT 10;

INSERT INTO ch.marts.mart_customer (section, country, customers, orders, revenue, avg_check)
SELECT 'by_country', c.country,
       count(DISTINCT c.customer_key), count(*), sum(f.total_price),
       round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_customer c ON c.customer_key = f.customer_key
GROUP BY c.country;

INSERT INTO ch.marts.mart_customer
    (section, customer_key, customer_name, email, country, orders, revenue, avg_check)
SELECT 'avg_check',
       c.customer_key, c.first_name || ' ' || c.last_name, c.email, c.country,
       count(*), sum(f.total_price), round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_customer c ON c.customer_key = f.customer_key
GROUP BY c.customer_key, c.first_name, c.last_name, c.email, c.country;

CREATE TABLE ch.marts.mart_time (
    section           varchar,
    year              integer,
    quarter           integer,
    month             integer,
    month_name        varchar,
    orders            bigint,
    units_sold        bigint,
    revenue           decimal(14,2),
    avg_order         decimal(14,2),
    avg_units         double,
    prev_revenue      decimal(14,2),
    change_pct        double,
    share_of_year_pct double
);

INSERT INTO ch.marts.mart_time
    (section, year, quarter, month, month_name, orders, units_sold, revenue,
     avg_order, avg_units, prev_revenue, change_pct, share_of_year_pct)
SELECT 'by_month', year, quarter, month, month_name, orders, units_sold, revenue,
       round(revenue / orders, 2),
       round(units_sold * 1.0 / orders, 2),
       prev_revenue,
       round(CAST((revenue - prev_revenue) * 100 / prev_revenue AS double), 2),
       round(CAST(revenue * 100 / year_revenue AS double), 2)
FROM (
    SELECT d.year, d.quarter, d.month, d.month_name,
           count(*) AS orders, sum(f.quantity) AS units_sold, sum(f.total_price) AS revenue,
           lag(sum(f.total_price)) OVER (ORDER BY d.year, d.month) AS prev_revenue,
           sum(sum(f.total_price)) OVER (PARTITION BY d.year)      AS year_revenue
    FROM ch.dwh.fact_sales f
    JOIN ch.dwh.dim_date d ON d.date_key = f.date_key
    GROUP BY d.year, d.quarter, d.month, d.month_name
);

INSERT INTO ch.marts.mart_time
    (section, year, quarter, orders, units_sold, revenue, avg_order, prev_revenue, change_pct)
SELECT 'by_quarter', year, quarter, orders, units_sold, revenue,
       round(revenue / orders, 2),
       prev_revenue,
       round(CAST((revenue - prev_revenue) * 100 / prev_revenue AS double), 2)
FROM (
    SELECT d.year, d.quarter,
           count(*) AS orders, sum(f.quantity) AS units_sold, sum(f.total_price) AS revenue,
           lag(sum(f.total_price)) OVER (ORDER BY d.year, d.quarter) AS prev_revenue
    FROM ch.dwh.fact_sales f
    JOIN ch.dwh.dim_date d ON d.date_key = f.date_key
    GROUP BY d.year, d.quarter
);

INSERT INTO ch.marts.mart_time
    (section, year, orders, units_sold, revenue, avg_order, avg_units)
SELECT 'by_year', d.year, count(*), sum(f.quantity), sum(f.total_price),
       round(sum(f.total_price) / count(*), 2),
       round(avg(f.quantity), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_date d ON d.date_key = f.date_key
GROUP BY d.year;

CREATE TABLE ch.marts.mart_store (
    section    varchar,
    place      bigint,
    store_key  bigint,
    store_name varchar,
    city       varchar,
    country    varchar,
    stores     bigint,
    orders     bigint,
    revenue    decimal(14,2),
    avg_check  decimal(14,2)
);

INSERT INTO ch.marts.mart_store
    (section, place, store_key, store_name, city, country, orders, revenue, avg_check)
SELECT 'top5_stores',
       row_number() OVER (ORDER BY sum(f.total_price) DESC),
       s.store_key, s.store_name, s.city, s.country,
       count(*), sum(f.total_price), round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_store s ON s.store_key = f.store_key
GROUP BY s.store_key, s.store_name, s.city, s.country
ORDER BY sum(f.total_price) DESC
LIMIT 5;

INSERT INTO ch.marts.mart_store (section, city, country, stores, orders, revenue, avg_check)
SELECT 'by_city', s.city, s.country,
       count(DISTINCT s.store_key), count(*), sum(f.total_price),
       round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_store s ON s.store_key = f.store_key
GROUP BY s.city, s.country;

INSERT INTO ch.marts.mart_store (section, country, stores, orders, revenue, avg_check)
SELECT 'by_country', s.country,
       count(DISTINCT s.store_key), count(*), sum(f.total_price),
       round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_store s ON s.store_key = f.store_key
GROUP BY s.country;

INSERT INTO ch.marts.mart_store
    (section, store_key, store_name, city, country, orders, revenue, avg_check)
SELECT 'avg_check', s.store_key, s.store_name, s.city, s.country,
       count(*), sum(f.total_price), round(sum(f.total_price) / count(*), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_store s ON s.store_key = f.store_key
GROUP BY s.store_key, s.store_name, s.city, s.country;

CREATE TABLE ch.marts.mart_supplier (
    section       varchar,
    place         bigint,
    supplier_key  bigint,
    supplier_name varchar,
    country       varchar,
    suppliers     bigint,
    orders        bigint,
    units_sold    bigint,
    revenue       decimal(14,2),
    avg_price     decimal(14,2)
);

INSERT INTO ch.marts.mart_supplier
    (section, place, supplier_key, supplier_name, country, orders, units_sold, revenue)
SELECT 'top5_suppliers',
       row_number() OVER (ORDER BY sum(f.total_price) DESC),
       s.supplier_key, s.supplier_name, s.country,
       count(*), sum(f.quantity), sum(f.total_price)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_supplier s ON s.supplier_key = f.supplier_key
GROUP BY s.supplier_key, s.supplier_name, s.country
ORDER BY sum(f.total_price) DESC
LIMIT 5;

INSERT INTO ch.marts.mart_supplier
    (section, supplier_key, supplier_name, country, orders, units_sold, revenue, avg_price)
SELECT 'avg_price', s.supplier_key, s.supplier_name, s.country,
       count(*), sum(f.quantity), sum(f.total_price), round(avg(f.unit_price), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_supplier s ON s.supplier_key = f.supplier_key
GROUP BY s.supplier_key, s.supplier_name, s.country;

INSERT INTO ch.marts.mart_supplier
    (section, country, suppliers, orders, units_sold, revenue, avg_price)
SELECT 'by_country', s.country,
       count(DISTINCT s.supplier_key), count(*), sum(f.quantity), sum(f.total_price),
       round(avg(f.unit_price), 2)
FROM ch.dwh.fact_sales f
JOIN ch.dwh.dim_supplier s ON s.supplier_key = f.supplier_key
GROUP BY s.country;

CREATE TABLE ch.marts.mart_quality (
    section      varchar,
    place        bigint,
    product_key  bigint,
    product_name varchar,
    brand        varchar,
    category     varchar,
    avg_rating   double,
    reviews      bigint,
    units_sold   bigint,
    revenue      decimal(14,2),
    corr_value   double
);

INSERT INTO ch.marts.mart_quality
    (section, place, product_key, product_name, brand, category, avg_rating, reviews)
SELECT 'top_rating',
       row_number() OVER (ORDER BY avg_rating DESC, reviews DESC),
       product_key, product_name, brand, category, avg_rating, reviews
FROM ch.dwh.dim_product
ORDER BY avg_rating DESC, reviews DESC
LIMIT 10;

INSERT INTO ch.marts.mart_quality
    (section, place, product_key, product_name, brand, category, avg_rating, reviews)
SELECT 'bottom_rating',
       row_number() OVER (ORDER BY avg_rating ASC, reviews DESC),
       product_key, product_name, brand, category, avg_rating, reviews
FROM ch.dwh.dim_product
ORDER BY avg_rating ASC, reviews DESC
LIMIT 10;

INSERT INTO ch.marts.mart_quality (section, units_sold, revenue, corr_value)
SELECT 'corr_rating_sales', sum(units_sold), sum(revenue),
       round(corr(avg_rating, units_sold), 4)
FROM (
    SELECT p.avg_rating, sum(f.quantity) AS units_sold, sum(f.total_price) AS revenue
    FROM ch.dwh.fact_sales f
    JOIN ch.dwh.dim_product p ON p.product_key = f.product_key
    GROUP BY p.product_key, p.avg_rating
);

INSERT INTO ch.marts.mart_quality
    (section, place, product_key, product_name, brand, category, avg_rating, reviews)
SELECT 'top_reviews',
       row_number() OVER (ORDER BY reviews DESC, avg_rating DESC),
       product_key, product_name, brand, category, avg_rating, reviews
FROM ch.dwh.dim_product
ORDER BY reviews DESC, avg_rating DESC
LIMIT 10;
