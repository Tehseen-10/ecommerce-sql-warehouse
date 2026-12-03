WITH product_revenue AS (
    SELECT
        p.category_id,
        p.category_name,
        p.product_id,
        p.product_name,
        SUM(f.net_amount) AS net_revenue

    FROM mart.fact_order_item f

    INNER JOIN mart.dim_product p
        ON f.product_key = p.product_key

    WHERE f.order_status NOT IN ('cancelled', 'returned')

    GROUP BY
        p.category_id,
        p.category_name,
        p.product_id,
        p.product_name
),

ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY category_id
            ORDER BY net_revenue DESC
        ) AS category_rank

    FROM product_revenue
)

SELECT
    category_name,
    product_id,
    product_name,
    ROUND(net_revenue, 2) AS net_revenue,
    category_rank

FROM ranked_products

WHERE category_rank = 1

ORDER BY category_name;