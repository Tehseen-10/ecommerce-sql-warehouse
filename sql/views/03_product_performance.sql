CREATE OR REPLACE VIEW mart.vw_product_performance AS

SELECT
    p.product_id,
    p.sku,
    p.product_name,
    p.category_id,
    p.category_name,

    COALESCE(SUM(f.quantity), 0) AS units_sold,

    COUNT(DISTINCT f.order_id) AS total_orders,

    ROUND(COALESCE(SUM(f.gross_amount), 0), 2) AS gross_sales,

    ROUND(COALESCE(SUM(f.discount_amount), 0), 2) AS total_discounts,

    ROUND(COALESCE(SUM(f.net_amount), 0), 2) AS net_sales,

    ROUND(COALESCE(SUM(f.total_cost), 0), 2) AS total_cost,

    ROUND(COALESCE(SUM(f.estimated_gross_profit), 0), 2) AS gross_profit,

    ROUND(
        100.0 * SUM(f.estimated_gross_profit)
        / NULLIF(SUM(f.net_amount), 0),
        2
    ) AS gross_margin_percentage

FROM mart.dim_product p

LEFT JOIN mart.fact_order_item f
    ON p.product_key = f.product_key
    AND f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    p.product_id,
    p.sku,
    p.product_name,
    p.category_id,
    p.category_name;

SELECT *
FROM mart.vw_product_performance
ORDER BY net_sales DESC;