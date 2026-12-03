EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.calendar_year,
    d.month_number,
    SUM(f.net_amount) AS net_sales

FROM mart.fact_order_item f

INNER JOIN mart.dim_date d
    ON f.order_date_key = d.date_key

WHERE d.calendar_year = 2026
  AND d.month_number = 10
  AND f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    d.calendar_year,
    d.month_number;


CREATE INDEX IF NOT EXISTS idx_fact_order_item_order_date_key
ON mart.fact_order_item (order_date_key);

ANALYZE mart.fact_order_item;


EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.calendar_year,
    d.month_number,
    SUM(f.net_amount) AS net_sales

FROM mart.fact_order_item f

INNER JOIN mart.dim_date d
    ON f.order_date_key = d.date_key

WHERE d.calendar_year = 2026
  AND d.month_number = 10
  AND f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    d.calendar_year,
    d.month_number;