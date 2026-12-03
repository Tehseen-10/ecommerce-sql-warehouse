CREATE OR REPLACE VIEW mart.vw_inventory_status AS

WITH latest_inventory AS (
    SELECT
        i.inventory_id,
        i.product_id,
        i.warehouse_code,
        i.quantity_on_hand,
        i.quantity_reserved,
        i.reorder_level,
        i.snapshot_at,

        ROW_NUMBER() OVER (
            PARTITION BY i.product_id, i.warehouse_code
            ORDER BY i.snapshot_at DESC
        ) AS row_num

    FROM core.inventory i
)

SELECT
    p.product_id,
    p.sku,
    p.product_name,
    p.category_name,

    i.warehouse_code,
    i.quantity_on_hand,
    i.quantity_reserved,

    i.quantity_on_hand - i.quantity_reserved AS available_stock,

    i.reorder_level,
    i.snapshot_at,

    CASE
        WHEN i.quantity_on_hand - i.quantity_reserved <= 0
            THEN 'out_of_stock'

        WHEN i.quantity_on_hand - i.quantity_reserved <= i.reorder_level
            THEN 'reorder_required'

        ELSE 'healthy'
    END AS inventory_status

FROM latest_inventory i

INNER JOIN mart.dim_product p
    ON i.product_id = p.product_id

WHERE i.row_num = 1;

SELECT *
FROM mart.vw_inventory_status
ORDER BY available_stock ASC;