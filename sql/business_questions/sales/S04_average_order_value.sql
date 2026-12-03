WITH order_totals AS (
    SELECT
        order_id,
        SUM(net_amount) AS order_net_sales
    FROM mart.fact_order_item
    WHERE order_status NOT IN ('cancelled', 'returned')
    GROUP BY order_id
)

SELECT
    COUNT(*) AS total_orders,
    ROUND(SUM(order_net_sales), 2) AS total_net_sales,
    ROUND(AVG(order_net_sales), 2) AS average_order_value
FROM order_totals;