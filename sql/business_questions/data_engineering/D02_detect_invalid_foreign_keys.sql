SELECT
    'raw.orders' AS source_table,
    'customer_id' AS foreign_key_column,
    r.customer_id AS invalid_value
FROM raw.orders r
WHERE NULLIF(BTRIM(r.customer_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.customers c
    WHERE c.customer_id::text = BTRIM(r.customer_id)
)

UNION ALL

SELECT
    'raw.order_items',
    'order_id',
    r.order_id
FROM raw.order_items r
WHERE NULLIF(BTRIM(r.order_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.orders o
    WHERE o.order_id::text = BTRIM(r.order_id)
)

UNION ALL

SELECT
    'raw.order_items',
    'product_id',
    r.product_id
FROM raw.order_items r
WHERE NULLIF(BTRIM(r.product_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.products p
    WHERE p.product_id::text = BTRIM(r.product_id)
)

UNION ALL

SELECT
    'raw.products',
    'category_id',
    r.category_id
FROM raw.products r
WHERE NULLIF(BTRIM(r.category_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.categories c
    WHERE c.category_id::text = BTRIM(r.category_id)
)

UNION ALL

SELECT
    'raw.payments',
    'order_id',
    r.order_id
FROM raw.payments r
WHERE NULLIF(BTRIM(r.order_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.orders o
    WHERE o.order_id::text = BTRIM(r.order_id)
)

UNION ALL

SELECT
    'raw.shipments',
    'order_id',
    r.order_id
FROM raw.shipments r
WHERE NULLIF(BTRIM(r.order_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.orders o
    WHERE o.order_id::text = BTRIM(r.order_id)
)

UNION ALL

SELECT
    'raw.inventory',
    'product_id',
    r.product_id
FROM raw.inventory r
WHERE NULLIF(BTRIM(r.product_id), '') IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM core.products p
    WHERE p.product_id::text = BTRIM(r.product_id)
);