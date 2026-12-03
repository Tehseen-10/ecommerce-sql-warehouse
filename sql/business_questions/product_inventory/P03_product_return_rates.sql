WITH product_returns AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_name,

        COUNT(DISTINCT f.order_id) FILTER (
            WHERE f.order_status <> 'cancelled'
        ) AS total_orders,

        COUNT(DISTINCT f.order_id) FILTER (
            WHERE f.order_status = 'returned'
        ) AS returned_orders

    FROM mart.fact_order_item f

    INNER JOIN mart.dim_product p
        ON f.product_key = p.product_key

    GROUP BY
        p.product_id,
        p.product_name,
        p.category_name
)

SELECT
    product_id,
    product_name,
    category_name,
    total_orders,
    returned_orders,

    ROUND(
        100.0 * returned_orders / NULLIF(total_orders, 0),
        2
    ) AS return_rate_percentage

FROM product_returns

WHERE total_orders > 0

ORDER BY
    return_rate_percentage DESC,
    returned_orders DESC;