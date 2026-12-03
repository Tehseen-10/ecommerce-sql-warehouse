WITH customer_orders AS (
    SELECT
        c.customer_key,
        COUNT(DISTINCT f.order_id) AS total_orders
    FROM mart.dim_customer c
    LEFT JOIN mart.fact_order_item f
        ON c.customer_key = f.customer_key
        AND f.order_status NOT IN ('cancelled', 'returned')
    GROUP BY c.customer_key
)

SELECT
    ROUND(AVG(total_orders), 2) AS average_orders_per_customer,
    COUNT(*) AS total_customers
FROM customer_orders;