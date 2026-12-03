SELECT
    p.product_id,
    p.sku,
    p.product_name,

    SUM(f.quantity) AS units_sold,
    ROUND(SUM(f.net_amount), 2) AS net_sales,
    ROUND(SUM(f.total_cost), 2) AS total_cost,
    ROUND(SUM(f.estimated_gross_profit), 2) AS gross_profit

FROM mart.fact_order_item f

INNER JOIN mart.dim_product p
    ON f.product_key = p.product_key

WHERE f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    p.product_id,
    p.sku,
    p.product_name

ORDER BY
    gross_profit DESC

LIMIT 10;