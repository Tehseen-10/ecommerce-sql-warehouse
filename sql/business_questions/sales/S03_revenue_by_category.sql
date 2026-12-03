SELECT
    p.category_id,
    p.category_name,

    COUNT(DISTINCT f.order_id) AS total_orders,

    SUM(f.gross_amount) AS gross_sales,

    SUM(f.discount_amount) AS total_discounts,

    SUM(f.net_amount) AS net_sales

FROM mart.fact_order_item f

INNER JOIN mart.dim_product p
    ON f.product_key = p.product_key

WHERE f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    p.category_id,
    p.category_name

ORDER BY
    net_sales DESC;