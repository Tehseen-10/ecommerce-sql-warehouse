WITH product_metrics AS (
    SELECT
        p.product_id,
        p.product_name,
        p.category_name,
        SUM(f.net_amount) AS net_sales,
        SUM(f.estimated_gross_profit) AS gross_profit

    FROM mart.fact_order_item f

    INNER JOIN mart.dim_product p
        ON f.product_key = p.product_key

    WHERE f.order_status NOT IN ('cancelled', 'returned')

    GROUP BY
        p.product_id,
        p.product_name,
        p.category_name
),

product_margins AS (
    SELECT
        *,
        100.0 * gross_profit / NULLIF(net_sales, 0) AS gross_margin_percentage
    FROM product_metrics
),

benchmarks AS (
    SELECT
        AVG(net_sales) AS average_revenue,
        AVG(gross_margin_percentage) AS average_margin
    FROM product_margins
    WHERE net_sales > 0
)

SELECT
    pm.product_id,
    pm.product_name,
    pm.category_name,
    ROUND(pm.net_sales, 2) AS net_sales,
    ROUND(pm.gross_profit, 2) AS gross_profit,
    ROUND(pm.gross_margin_percentage, 2) AS gross_margin_percentage

FROM product_margins pm
CROSS JOIN benchmarks b

WHERE pm.net_sales > b.average_revenue
  AND pm.gross_margin_percentage < b.average_margin

ORDER BY pm.net_sales DESC;