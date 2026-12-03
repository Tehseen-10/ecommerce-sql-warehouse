CREATE OR REPLACE VIEW mart.vw_customer_lifetime_value AS

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.country_code,

    COUNT(DISTINCT f.order_id) AS total_orders,

    ROUND(
        COALESCE(SUM(f.net_amount), 0),
        2
    ) AS lifetime_net_sales,

    MAX(f.created_at) AS last_order_item_date

FROM mart.dim_customer c

LEFT JOIN mart.fact_order_item f
    ON c.customer_key = f.customer_key
    AND f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    c.country_code;

SELECT *
FROM mart.vw_customer_lifetime_value
ORDER BY lifetime_net_sales DESC;
