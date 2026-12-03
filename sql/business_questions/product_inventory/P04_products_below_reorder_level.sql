WITH latest_inventory AS (
    SELECT
        product_id,
        warehouse_code,
        quantity_on_hand,
        quantity_reserved,
        reorder_level,
        snapshot_at,

        ROW_NUMBER() OVER (
            PARTITION BY product_id, warehouse_code
            ORDER BY snapshot_at DESC
        ) AS row_num

    FROM core.inventory
)

SELECT
    p.product_id,
    p.sku,
    p.product_name,
    i.warehouse_code,
    i.quantity_on_hand,
    i.quantity_reserved,
    i.quantity_on_hand - i.quantity_reserved AS available_stock,
    i.reorder_level,
    i.snapshot_at

FROM latest_inventory i

INNER JOIN core.products p
    ON i.product_id = p.product_id

WHERE i.row_num = 1
  AND (i.quantity_on_hand - i.quantity_reserved) < i.reorder_level

ORDER BY available_stock ASC;