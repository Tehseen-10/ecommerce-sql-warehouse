SELECT
    p.product_id,
    p.sku,
    p.product_name,
    p.category_name,
    p.unit_price,
    p.is_active

FROM mart.dim_product p

LEFT JOIN mart.fact_order_item f
    ON p.product_key = f.product_key
    AND f.order_status NOT IN ('cancelled', 'returned')

WHERE f.product_key IS NULL

ORDER BY p.product_id;