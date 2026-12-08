SELECT 'ch.default.mock_data' AS tbl, count(*) AS rows_cnt FROM ch.default.mock_data
UNION ALL
SELECT 'pg.public.mock_data', count(*) FROM pg.public.mock_data;

SELECT 'fact_sales' AS tbl, count(*) AS rows_cnt FROM ch.dwh.fact_sales
UNION ALL SELECT 'dim_customer', count(*) FROM ch.dwh.dim_customer
UNION ALL SELECT 'dim_seller',   count(*) FROM ch.dwh.dim_seller
UNION ALL SELECT 'dim_product',  count(*) FROM ch.dwh.dim_product
UNION ALL SELECT 'dim_store',    count(*) FROM ch.dwh.dim_store
UNION ALL SELECT 'dim_supplier', count(*) FROM ch.dwh.dim_supplier
UNION ALL SELECT 'dim_date',     count(*) FROM ch.dwh.dim_date;

SELECT
    count_if(c.customer_key IS NULL) AS no_customer,
    count_if(se.seller_key IS NULL)  AS no_seller,
    count_if(p.product_key IS NULL)  AS no_product,
    count_if(st.store_key IS NULL)   AS no_store,
    count_if(su.supplier_key IS NULL) AS no_supplier,
    count_if(d.date_key IS NULL)     AS no_date
FROM ch.dwh.fact_sales f
LEFT JOIN ch.dwh.dim_customer c  ON c.customer_key  = f.customer_key
LEFT JOIN ch.dwh.dim_seller   se ON se.seller_key   = f.seller_key
LEFT JOIN ch.dwh.dim_product  p  ON p.product_key   = f.product_key
LEFT JOIN ch.dwh.dim_store    st ON st.store_key    = f.store_key
LEFT JOIN ch.dwh.dim_supplier su ON su.supplier_key = f.supplier_key
LEFT JOIN ch.dwh.dim_date     d  ON d.date_key      = f.date_key;

SELECT count_if(sale_date IS NULL) AS null_dates,
       min(sale_date) AS first_day, max(sale_date) AS last_day,
       count(DISTINCT month) AS months
FROM ch.dwh.dim_date;

SELECT
    (SELECT sum(total_price) FROM ch.dwh.fact_sales) AS fact_revenue,
    (SELECT sum(CAST(sale_total_price AS decimal(12,2))) FROM ch.default.mock_data)
  + (SELECT sum(CAST(sale_total_price AS decimal(12,2))) FROM pg.public.mock_data) AS source_revenue;

SELECT 'mart_product' AS mart, section, count(*) AS rows_cnt FROM ch.marts.mart_product GROUP BY section
UNION ALL SELECT 'mart_customer', section, count(*) FROM ch.marts.mart_customer GROUP BY section
UNION ALL SELECT 'mart_time',     section, count(*) FROM ch.marts.mart_time     GROUP BY section
UNION ALL SELECT 'mart_store',    section, count(*) FROM ch.marts.mart_store    GROUP BY section
UNION ALL SELECT 'mart_supplier', section, count(*) FROM ch.marts.mart_supplier GROUP BY section
UNION ALL SELECT 'mart_quality',  section, count(*) FROM ch.marts.mart_quality  GROUP BY section
ORDER BY 1, 2;

SELECT place, store_name, city, country, revenue, avg_check
FROM ch.marts.mart_store WHERE section = 'top5_stores' ORDER BY place;

SELECT corr_value FROM ch.marts.mart_quality WHERE section = 'corr_rating_sales';
