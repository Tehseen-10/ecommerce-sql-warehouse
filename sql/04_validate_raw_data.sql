
WITH checks AS (

    SELECT
        'Duplicate category IDs' AS check_name,
        COUNT(*) AS issue_count
    FROM (
        SELECT category_id
        FROM raw.categories
        GROUP BY category_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate customer IDs',
        COUNT(*)
    FROM (
        SELECT customer_id
        FROM raw.customers
        GROUP BY customer_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate customer emails',
        COUNT(*)
    FROM (
        SELECT LOWER(BTRIM(email))
        FROM raw.customers
        WHERE NULLIF(BTRIM(email), '') IS NOT NULL
        GROUP BY LOWER(BTRIM(email))
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate product IDs',
        COUNT(*)
    FROM (
        SELECT product_id
        FROM raw.products
        GROUP BY product_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate product SKUs',
        COUNT(*)
    FROM (
        SELECT sku
        FROM raw.products
        GROUP BY sku
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate order IDs',
        COUNT(*)
    FROM (
        SELECT order_id
        FROM raw.orders
        GROUP BY order_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate order numbers',
        COUNT(*)
    FROM (
        SELECT order_number
        FROM raw.orders
        GROUP BY order_number
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate order-item IDs',
        COUNT(*)
    FROM (
        SELECT order_item_id
        FROM raw.order_items
        GROUP BY order_item_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate payment IDs',
        COUNT(*)
    FROM (
        SELECT payment_id
        FROM raw.payments
        GROUP BY payment_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate shipment IDs',
        COUNT(*)
    FROM (
        SELECT shipment_id
        FROM raw.shipments
        GROUP BY shipment_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate inventory IDs',
        COUNT(*)
    FROM (
        SELECT inventory_id
        FROM raw.inventory
        GROUP BY inventory_id
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Orphan product categories',
        COUNT(*)
    FROM raw.products p
    WHERE NULLIF(BTRIM(p.category_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.categories c
          WHERE c.category_id = p.category_id
      )

    UNION ALL

    SELECT
        'Orphan order customers',
        COUNT(*)
    FROM raw.orders o
    WHERE NULLIF(BTRIM(o.customer_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.customers c
          WHERE c.customer_id = o.customer_id
      )

    UNION ALL

    SELECT
        'Orphan order-item orders',
        COUNT(*)
    FROM raw.order_items oi
    WHERE NULLIF(BTRIM(oi.order_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.orders o
          WHERE o.order_id = oi.order_id
      )

    UNION ALL

    SELECT
        'Orphan order-item products',
        COUNT(*)
    FROM raw.order_items oi
    WHERE NULLIF(BTRIM(oi.product_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.products p
          WHERE p.product_id = oi.product_id
      )

    UNION ALL

    SELECT
        'Orphan payment orders',
        COUNT(*)
    FROM raw.payments p
    WHERE NULLIF(BTRIM(p.order_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.orders o
          WHERE o.order_id = p.order_id
      )

    UNION ALL

    SELECT
        'Orphan shipment orders',
        COUNT(*)
    FROM raw.shipments s
    WHERE NULLIF(BTRIM(s.order_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.orders o
          WHERE o.order_id = s.order_id
      )

    UNION ALL

    SELECT
        'Orphan inventory products',
        COUNT(*)
    FROM raw.inventory i
    WHERE NULLIF(BTRIM(i.product_id), '') IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM raw.products p
          WHERE p.product_id = i.product_id
      )

    UNION ALL

    SELECT
        'Duplicate payment transaction references',
        COUNT(*)
    FROM (
        SELECT transaction_reference
        FROM raw.payments
        WHERE NULLIF(BTRIM(transaction_reference), '') IS NOT NULL
        GROUP BY transaction_reference
        HAVING COUNT(*) > 1
    ) duplicates

    UNION ALL

    SELECT
        'Duplicate inventory snapshots',
        COUNT(*)
    FROM (
        SELECT
            product_id,
            warehouse_code,
            snapshot_at
        FROM raw.inventory
        GROUP BY
            product_id,
            warehouse_code,
            snapshot_at
        HAVING COUNT(*) > 1
    ) duplicates
)

SELECT
    check_name,
    issue_count,
    CASE
        WHEN issue_count = 0 THEN 'PASS'
        ELSE 'REVIEW'
    END AS result
FROM checks
ORDER BY check_name;
