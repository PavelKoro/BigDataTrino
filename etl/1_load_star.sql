DROP TABLE IF EXISTS ch.dwh.src_sales;
DROP TABLE IF EXISTS ch.dwh.stg_sales;
DROP TABLE IF EXISTS ch.dwh.fact_sales;
DROP TABLE IF EXISTS ch.dwh.dim_customer;
DROP TABLE IF EXISTS ch.dwh.dim_seller;
DROP TABLE IF EXISTS ch.dwh.dim_product;
DROP TABLE IF EXISTS ch.dwh.dim_store;
DROP TABLE IF EXISTS ch.dwh.dim_supplier;
DROP TABLE IF EXISTS ch.dwh.dim_date;
CREATE SCHEMA IF NOT EXISTS ch.dwh;

CREATE TABLE ch.dwh.src_sales AS
SELECT 'ch' AS source, * FROM ch.default.mock_data
UNION ALL
SELECT 'pg' AS source, * FROM pg.public.mock_data;

CREATE TABLE ch.dwh.stg_sales AS
SELECT
    row_number() OVER ()                                         AS sale_id,
    source,
    CAST(date_parse(sale_date, '%c/%e/%Y') AS date)              AS sale_date,
    CAST(sale_quantity AS integer)                               AS quantity,
    CAST(product_price AS decimal(12,2))                         AS unit_price,
    CAST(sale_total_price AS decimal(12,2))                      AS total_price,
    dense_rank() OVER (ORDER BY customer_email)                  AS customer_key,
    dense_rank() OVER (ORDER BY seller_email)                    AS seller_key,
    dense_rank() OVER (ORDER BY store_name, store_city, store_country) AS store_key,
    dense_rank() OVER (ORDER BY supplier_name, supplier_country) AS supplier_key,
    dense_rank() OVER (ORDER BY product_name, product_brand, product_category) AS product_key,
    customer_email, customer_first_name, customer_last_name,
    CAST(customer_age AS integer)                                AS customer_age,
    customer_country, nullif(customer_postal_code, '')           AS customer_postal_code,
    customer_pet_type, customer_pet_name, customer_pet_breed,
    seller_email, seller_first_name, seller_last_name,
    seller_country, nullif(seller_postal_code, '')               AS seller_postal_code,
    product_name, product_brand, product_category, pet_category,
    product_color, product_size, product_material,
    CAST(product_weight AS double)                               AS product_weight,
    CAST(product_rating AS double)                               AS product_rating,
    CAST(product_reviews AS integer)                             AS product_reviews,
    store_name, store_location, store_city, nullif(store_state, '') AS store_state,
    store_country, store_phone, store_email,
    supplier_name, supplier_contact, supplier_email, supplier_phone,
    supplier_address, supplier_city, supplier_country
FROM ch.dwh.src_sales;

CREATE TABLE ch.dwh.dim_customer AS
SELECT customer_key,
       min(customer_email)       AS email,
       min(customer_first_name)  AS first_name,
       min(customer_last_name)   AS last_name,
       min(customer_age)         AS age,
       min(customer_country)     AS country,
       min(customer_postal_code) AS postal_code,
       min(customer_pet_type)    AS pet_type,
       min(customer_pet_name)    AS pet_name,
       min(customer_pet_breed)   AS pet_breed
FROM ch.dwh.stg_sales
GROUP BY customer_key;

CREATE TABLE ch.dwh.dim_seller AS
SELECT seller_key,
       min(seller_email)       AS email,
       min(seller_first_name)  AS first_name,
       min(seller_last_name)   AS last_name,
       min(seller_country)     AS country,
       min(seller_postal_code) AS postal_code
FROM ch.dwh.stg_sales
GROUP BY seller_key;

CREATE TABLE ch.dwh.dim_product AS
SELECT product_key,
       min(product_name)                          AS product_name,
       min(product_brand)                         AS brand,
       min(product_category)                      AS category,
       min(pet_category)                          AS pet_category,
       round(avg(unit_price), 2)                  AS avg_price,
       round(avg(product_rating), 2)              AS avg_rating,
       sum(product_reviews)                       AS reviews,
       count(*)                                   AS cards
FROM ch.dwh.stg_sales
GROUP BY product_key;

CREATE TABLE ch.dwh.dim_store AS
SELECT store_key,
       min(store_name)     AS store_name,
       min(store_location) AS location,
       min(store_city)     AS city,
       min(store_state)    AS state,
       min(store_country)  AS country,
       min(store_phone)    AS phone,
       min(store_email)    AS email
FROM ch.dwh.stg_sales
GROUP BY store_key;

CREATE TABLE ch.dwh.dim_supplier AS
SELECT supplier_key,
       min(supplier_name)    AS supplier_name,
       min(supplier_country) AS country,
       min(supplier_city)    AS city,
       min(supplier_contact) AS contact,
       min(supplier_email)   AS email,
       min(supplier_phone)   AS phone
FROM ch.dwh.stg_sales
GROUP BY supplier_key;

CREATE TABLE ch.dwh.dim_date AS
SELECT DISTINCT
       year(sale_date) * 10000 + month(sale_date) * 100 + day(sale_date) AS date_key,
       sale_date,
       year(sale_date)                    AS year,
       quarter(sale_date)                 AS quarter,
       month(sale_date)                   AS month,
       format_datetime(sale_date, 'MMMM') AS month_name,
       day_of_week(sale_date)             AS day_of_week
FROM ch.dwh.stg_sales;

CREATE TABLE ch.dwh.fact_sales AS
SELECT sale_id,
       year(sale_date) * 10000 + month(sale_date) * 100 + day(sale_date) AS date_key,
       customer_key, seller_key, product_key, store_key, supplier_key,
       quantity, unit_price, total_price
FROM ch.dwh.stg_sales;

DROP TABLE ch.dwh.src_sales;
DROP TABLE ch.dwh.stg_sales;
