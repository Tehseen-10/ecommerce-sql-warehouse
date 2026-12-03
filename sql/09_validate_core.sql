
WITH order_totals AS (
    SELECT
        order_id,
        SUM(quantity * unit_price - discount_amount) AS order_total
    FROM core.order_items
    GROUP BY order_id
),

shipment_counts AS (
    SELECT
        order_id,
        COUNT(*) AS shipment_count
    FROM core.shipments
    GROUP BY order_id
),

checks AS (

    SELECT 'categories row count mismatch' AS check_name,
        ABS(COUNT(*) - 10) AS issue_count
    FROM core.categories

    UNION ALL

    SELECT 'customers row count mismatch',
        ABS(COUNT(*) - 3000)
    FROM core.customers

    UNION ALL

    SELECT 'products row count mismatch',
        ABS(COUNT(*) - 500)
    FROM core.products

    UNION ALL

    SELECT 'orders row count mismatch',
        ABS(COUNT(*) - 12000)
    FROM core.orders

    UNION ALL

    SELECT 'order_items row count mismatch',
        ABS(COUNT(*) - 35790)
    FROM core.order_items

    UNION ALL

    SELECT 'payments row count mismatch',
        ABS(COUNT(*) - 15009)
    FROM core.payments

    UNION ALL

    SELECT 'shipments row count mismatch',
        ABS(COUNT(*) - 10526)
    FROM core.shipments

    UNION ALL

    SELECT 'inventory row count mismatch',
        ABS(COUNT(*) - 8000)
    FROM core.inventory

    UNION ALL

    SELECT 'duplicate category IDs', COUNT(*)
    FROM (
        SELECT category_id
        FROM core.categories
        GROUP BY category_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate customer IDs', COUNT(*)
    FROM (
        SELECT customer_id
        FROM core.customers
        GROUP BY customer_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate customer emails', COUNT(*)
    FROM (
        SELECT LOWER(BTRIM(email))
        FROM core.customers
        GROUP BY LOWER(BTRIM(email))
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate product IDs', COUNT(*)
    FROM (
        SELECT product_id
        FROM core.products
        GROUP BY product_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate product SKUs', COUNT(*)
    FROM (
        SELECT sku
        FROM core.products
        GROUP BY sku
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate order IDs', COUNT(*)
    FROM (
        SELECT order_id
        FROM core.orders
        GROUP BY order_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate order numbers', COUNT(*)
    FROM (
        SELECT order_number
        FROM core.orders
        GROUP BY order_number
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate order-item IDs', COUNT(*)
    FROM (
        SELECT order_item_id
        FROM core.order_items
        GROUP BY order_item_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate payment IDs', COUNT(*)
    FROM (
        SELECT payment_id
        FROM core.payments
        GROUP BY payment_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate shipment IDs', COUNT(*)
    FROM (
        SELECT shipment_id
        FROM core.shipments
        GROUP BY shipment_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate inventory IDs', COUNT(*)
    FROM (
        SELECT inventory_id
        FROM core.inventory
        GROUP BY inventory_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid product categories', COUNT(*)
    FROM core.products p
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.categories c
        WHERE c.category_id = p.category_id
    )

    UNION ALL

    SELECT 'invalid order customers', COUNT(*)
    FROM core.orders o
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.customers c
        WHERE c.customer_id = o.customer_id
    )

    UNION ALL

    SELECT 'invalid order-item orders', COUNT(*)
    FROM core.order_items oi
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.orders o
        WHERE o.order_id = oi.order_id
    )

    UNION ALL

    SELECT 'invalid order-item products', COUNT(*)
    FROM core.order_items oi
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.products p
        WHERE p.product_id = oi.product_id
    )

    UNION ALL

    SELECT 'invalid payment orders', COUNT(*)
    FROM core.payments p
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.orders o
        WHERE o.order_id = p.order_id
    )

    UNION ALL

    SELECT 'invalid shipment orders', COUNT(*)
    FROM core.shipments s
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.orders o
        WHERE o.order_id = s.order_id
    )

    UNION ALL

    SELECT 'invalid inventory products', COUNT(*)
    FROM core.inventory i
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.products p
        WHERE p.product_id = i.product_id
    )

    UNION ALL

    SELECT 'invalid order statuses', COUNT(*)
    FROM core.orders
    WHERE order_status NOT IN (
        'pending', 'confirmed', 'shipped',
        'delivered', 'cancelled', 'returned'
    )

    UNION ALL

    SELECT 'negative product prices or costs', COUNT(*)
    FROM core.products
    WHERE unit_price < 0 OR unit_cost < 0

    UNION ALL

    SELECT 'invalid order-item quantities or discounts', COUNT(*)
    FROM core.order_items
    WHERE quantity <= 0
       OR unit_price < 0
       OR discount_amount < 0
       OR discount_amount > quantity * unit_price

    UNION ALL

    SELECT 'invalid payment amounts', COUNT(*)
    FROM core.payments
    WHERE amount < 0

    UNION ALL

    SELECT 'invalid payment statuses', COUNT(*)
    FROM core.payments
    WHERE payment_status NOT IN (
        'initiated', 'successful', 'failed',
        'pending', 'refunded'
    )

    UNION ALL

    SELECT 'payment amount mismatches', COUNT(*)
    FROM core.payments p
    JOIN order_totals ot
        ON p.order_id = ot.order_id
    WHERE p.amount <> ROUND(ot.order_total, 2)

    UNION ALL

    SELECT 'invalid payment timestamps or references', COUNT(*)
    FROM core.payments
    WHERE (
        payment_status = 'initiated'
        AND (
            payment_ts IS NOT NULL
            OR transaction_reference IS NOT NULL
        )
    )
    OR (
        payment_status <> 'initiated'
        AND (
            payment_ts IS NULL
            OR NULLIF(BTRIM(transaction_reference), '') IS NULL
        )
    )

    UNION ALL

    SELECT 'payments before order timestamps', COUNT(*)
    FROM core.payments p
    JOIN core.orders o
        ON p.order_id = o.order_id
    WHERE p.payment_ts < o.order_ts

    UNION ALL

    SELECT 'invalid shipment statuses', COUNT(*)
    FROM core.shipments
    WHERE shipment_status NOT IN ('pending', 'shipped',
        'in_transit', 'delivered', 'cancelled', 'exception')

    UNION ALL

    SELECT 'shipments linked to ineligible orders', COUNT(*)
    FROM core.shipments s
    JOIN core.orders o
        ON s.order_id = o.order_id
    WHERE o.order_status NOT IN ('shipped', 'delivered', 'returned')

    UNION ALL

    SELECT 'eligible orders without shipments', COUNT(*)
    FROM core.orders o
    WHERE o.order_status IN ('shipped', 'delivered', 'returned')
      AND NOT EXISTS (
          SELECT 1
          FROM core.shipments s
          WHERE s.order_id = o.order_id
      )

    UNION ALL

    SELECT 'orders with more than two shipments', COUNT(*)
    FROM shipment_counts
    WHERE shipment_count > 2

    UNION ALL

    SELECT 'invalid shipment chronology', COUNT(*)
    FROM core.shipments s
    JOIN core.orders o
        ON s.order_id = o.order_id
    WHERE s.shipped_at < o.order_ts
       OR s.estimated_delivery_at <= s.shipped_at
       OR (
           s.shipment_status = 'delivered'
           AND (
               s.delivered_at IS NULL
               OR s.delivered_at <= s.shipped_at
           )
       )
       OR (
           s.shipment_status = 'in_transit'
           AND s.delivered_at IS NOT NULL
       )

    UNION ALL

    SELECT 'invalid shipping costs', COUNT(*)
    FROM core.shipments
    WHERE shipping_cost < 0

    UNION ALL

    SELECT 'invalid inventory quantities', COUNT(*)
    FROM core.inventory
    WHERE quantity_on_hand < 0
       OR quantity_reserved < 0
       OR reorder_level < 0
       OR quantity_reserved > quantity_on_hand

    UNION ALL

    SELECT 'duplicate inventory snapshots', COUNT(*)
    FROM (
        SELECT product_id, warehouse_code, snapshot_at
        FROM core.inventory
        GROUP BY product_id, warehouse_code, snapshot_at
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'orders without order-item records', COUNT(*)
    FROM core.orders o
    WHERE NOT EXISTS (
        SELECT 1
        FROM core.order_items oi
        WHERE oi.order_id = o.order_id
    )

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
