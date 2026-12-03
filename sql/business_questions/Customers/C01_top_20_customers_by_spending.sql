SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country_code,

    COUNT(DISTINCT f.order_id) AS total_orders,

    ROUND(SUM(f.net_amount), 2) AS lifetime_spending

FROM mart.fact_order_item f

INNER JOIN mart.dim_customer c
    ON f.customer_key = c.customer_key

WHERE f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.country_code

ORDER BY
    lifetime_spending DESC

LIMIT 20;