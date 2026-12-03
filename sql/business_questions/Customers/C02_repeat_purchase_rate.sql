WITH customer_orders AS (
    SELECT
        customer_key,
        COUNT(DISTINCT order_id) AS total_orders
    FROM mart.fact_order_item
    WHERE order_status NOT IN ('cancelled', 'returned')
    GROUP BY customer_key
)

SELECT
    COUNT(*) AS total_customers,

    COUNT(*) FILTER (
        WHERE total_orders >= 2
    ) AS repeat_customers,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE total_orders >= 2
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_rate

FROM customer_orders;