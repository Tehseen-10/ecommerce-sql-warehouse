WITH inventory_history AS (
    SELECT
        i.product_id,
        p.product_name,
        p.sku,
        i.warehouse_code,
        i.snapshot_at,
        i.quantity_on_hand,
        i.quantity_reserved,

        LAG(i.quantity_on_hand) OVER (
            PARTITION BY i.product_id, i.warehouse_code
            ORDER BY i.snapshot_at
        ) AS previous_quantity,

        LAG(i.quantity_reserved) OVER (
            PARTITION BY i.product_id, i.warehouse_code
            ORDER BY i.snapshot_at
        ) AS previous_reserved

    FROM core.inventory i

    INNER JOIN mart.dim_product p
        ON i.product_id = p.product_id
)

SELECT
    product_id,
    product_name,
    sku,
    warehouse_code,
    snapshot_at,
    previous_quantity,
    quantity_on_hand,
    quantity_on_hand - previous_quantity AS stock_change,
    previous_reserved,
    quantity_reserved,
    quantity_reserved - previous_reserved AS reserved_change

FROM inventory_history

WHERE previous_quantity IS NOT NULL
  AND (
      quantity_on_hand <> previous_quantity
      OR quantity_reserved <> previous_reserved
  )

ORDER BY
    product_id,
    warehouse_code,
    snapshot_at;