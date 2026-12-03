SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.country_code,
    MAX(f.created_at) AS last_order_date

FROM mart.dim_customer c

LEFT JOIN mart.fact_order_item f
    ON c.customer_key = f.customer_key

GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.country_code

HAVING
    MAX(f.created_at) < CURRENT_DATE - INTERVAL '90 days'
    OR MAX(f.created_at) IS NULL

ORDER BY
    last_order_date NULLS FIRST;