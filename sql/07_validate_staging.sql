
WITH checks AS (

    SELECT 'categories row count mismatch' AS check_name,
        CASE WHEN COUNT(*) = 10 THEN 0 ELSE ABS(COUNT(*) - 10) END AS issue_count
    FROM staging.categories

    UNION ALL

    SELECT 'customers row count mismatch',
        CASE WHEN COUNT(*) = 3000 THEN 0 ELSE ABS(COUNT(*) - 3000) END
    FROM staging.customers

    UNION ALL

    SELECT 'products row count mismatch',
        CASE WHEN COUNT(*) = 500 THEN 0 ELSE ABS(COUNT(*) - 500) END
    FROM staging.products

    UNION ALL

    SELECT 'orders row count mismatch',
        CASE WHEN COUNT(*) = 12000 THEN 0 ELSE ABS(COUNT(*) - 12000) END
    FROM staging.orders

    UNION ALL

    SELECT 'order_items row count mismatch',
        CASE WHEN COUNT(*) = 35790 THEN 0 ELSE ABS(COUNT(*) - 35790) END
    FROM staging.order_items

    UNION ALL

    SELECT 'payments row count mismatch',
        CASE WHEN COUNT(*) = 15009 THEN 0 ELSE ABS(COUNT(*) - 15009) END
    FROM staging.payments

    UNION ALL

    SELECT 'shipments row count mismatch',
        CASE WHEN COUNT(*) = 10526 THEN 0 ELSE ABS(COUNT(*) - 10526) END
    FROM staging.shipments

    UNION ALL

    SELECT 'inventory row count mismatch',
        CASE WHEN COUNT(*) = 8000 THEN 0 ELSE ABS(COUNT(*) - 8000) END
    FROM staging.inventory

    UNION ALL

    SELECT 'missing category values', COUNT(*)
    FROM staging.categories
    WHERE category_id IS NULL OR NULLIF(BTRIM(category_name), '') IS NULL

    UNION ALL

    SELECT 'duplicate category IDs', COUNT(*)
    FROM (
        SELECT category_id
        FROM staging.categories
        GROUP BY category_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate category names', COUNT(*)
    FROM (
        SELECT LOWER(BTRIM(category_name))
        FROM staging.categories
        GROUP BY LOWER(BTRIM(category_name))
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'missing customer required values', COUNT(*)
    FROM staging.customers
    WHERE customer_id IS NULL
       OR NULLIF(BTRIM(email), '') IS NULL
       OR NULLIF(BTRIM(first_name), '') IS NULL
       OR NULLIF(BTRIM(last_name), '') IS NULL
       OR created_at IS NULL
       OR is_active IS NULL

    UNION ALL

    SELECT 'duplicate customer IDs', COUNT(*)
    FROM (
        SELECT customer_id
        FROM staging.customers
        GROUP BY customer_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate customer emails', COUNT(*)
    FROM (
        SELECT LOWER(BTRIM(email))
        FROM staging.customers
        WHERE NULLIF(BTRIM(email), '') IS NOT NULL
        GROUP BY LOWER(BTRIM(email))
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'missing product required values', COUNT(*)
    FROM staging.products
    WHERE product_id IS NULL
       OR NULLIF(BTRIM(sku), '') IS NULL
       OR NULLIF(BTRIM(product_name), '') IS NULL
       OR category_id IS NULL
       OR unit_price IS NULL
       OR unit_cost IS NULL
       OR is_active IS NULL
       OR created_at IS NULL

    UNION ALL

    SELECT 'duplicate product IDs', COUNT(*)
    FROM (
        SELECT product_id
        FROM staging.products
        GROUP BY product_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate product SKUs', COUNT(*)
    FROM (
        SELECT sku
        FROM staging.products
        GROUP BY sku
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid product categories', COUNT(*)
    FROM staging.products p
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.categories c
        WHERE c.category_id = p.category_id
    )

    UNION ALL

    SELECT 'negative product prices or costs', COUNT(*)
    FROM staging.products
    WHERE unit_price < 0 OR unit_cost < 0

    UNION ALL

    SELECT 'missing order required values', COUNT(*)
    FROM staging.orders
    WHERE order_id IS NULL
       OR NULLIF(BTRIM(order_number), '') IS NULL
       OR customer_id IS NULL
       OR order_ts IS NULL
       OR NULLIF(BTRIM(order_status), '') IS NULL
       OR NULLIF(BTRIM(currency_code), '') IS NULL
       OR updated_at IS NULL

    UNION ALL

    SELECT 'duplicate order IDs', COUNT(*)
    FROM (
        SELECT order_id
        FROM staging.orders
        GROUP BY order_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'duplicate order numbers', COUNT(*)
    FROM (
        SELECT order_number
        FROM staging.orders
        GROUP BY order_number
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid order customers', COUNT(*)
    FROM staging.orders o
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.customers c
        WHERE c.customer_id = o.customer_id
    )

    UNION ALL

    SELECT 'invalid order statuses', COUNT(*)
    FROM staging.orders
    WHERE order_status NOT IN (
        'pending', 'confirmed', 'shipped',
        'delivered', 'cancelled', 'returned'
    ) OR order_status IS NULL

    UNION ALL

    SELECT 'missing order-item required values', COUNT(*)
    FROM staging.order_items
    WHERE order_item_id IS NULL
       OR order_id IS NULL
       OR product_id IS NULL
       OR quantity IS NULL
       OR unit_price IS NULL
       OR discount_amount IS NULL
       OR created_at IS NULL

    UNION ALL

    SELECT 'duplicate order-item IDs', COUNT(*)
    FROM (
        SELECT order_item_id
        FROM staging.order_items
        GROUP BY order_item_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid order-item orders', COUNT(*)
    FROM staging.order_items oi
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.orders o
        WHERE o.order_id = oi.order_id
    )

    UNION ALL

    SELECT 'invalid order-item products', COUNT(*)
    FROM staging.order_items oi
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.products p
        WHERE p.product_id = oi.product_id
    )

    UNION ALL

    SELECT 'invalid order-item quantities', COUNT(*)
    FROM staging.order_items
    WHERE quantity <= 0

    UNION ALL

    SELECT 'invalid order-item prices or discounts', COUNT(*)
    FROM staging.order_items
    WHERE unit_price < 0
       OR discount_amount < 0
       OR discount_amount > quantity * unit_price

    UNION ALL

    SELECT 'missing payment required values', COUNT(*)
    FROM staging.payments
    WHERE payment_id IS NULL
       OR order_id IS NULL
       OR NULLIF(BTRIM(payment_method), '') IS NULL
       OR payment_status IS NULL
       OR amount IS NULL

    UNION ALL

    SELECT 'duplicate payment IDs', COUNT(*)
    FROM (
        SELECT payment_id
        FROM staging.payments
        GROUP BY payment_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid payment orders', COUNT(*)
    FROM staging.payments p
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.orders o
        WHERE o.order_id = p.order_id
    )

    UNION ALL

    SELECT 'invalid payment statuses', COUNT(*)
    FROM staging.payments
    WHERE payment_status NOT IN (
        'initiated', 'successful', 'failed', 'pending', 'refunded'
    ) OR payment_status IS NULL

    UNION ALL

    SELECT 'invalid payment methods', COUNT(*)
    FROM staging.payments
    WHERE payment_method NOT IN (
        'credit_card', 'debit_card', 'paypal',
        'bank_transfer', 'cash_on_delivery'
    ) OR payment_method IS NULL

    UNION ALL

    SELECT 'invalid payment amounts', COUNT(*)
    FROM staging.payments
    WHERE amount < 0

    UNION ALL

    SELECT 'invalid initiated payment details', COUNT(*)
    FROM staging.payments
    WHERE (
        payment_status = 'initiated'
        AND (
            payment_ts IS NOT NULL
            OR transaction_reference IS NOT NULL
        )
    ) OR (
        payment_status <> 'initiated'
        AND (
            payment_ts IS NULL
            OR NULLIF(BTRIM(transaction_reference), '') IS NULL
        )
    )

    UNION ALL

    SELECT 'duplicate transaction references', COUNT(*)
    FROM (
        SELECT transaction_reference
        FROM staging.payments
        WHERE transaction_reference IS NOT NULL
        GROUP BY transaction_reference
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'missing shipment required values', COUNT(*)
    FROM staging.shipments
    WHERE shipment_id IS NULL
       OR order_id IS NULL
       OR shipment_status IS NULL
       OR shipping_cost IS NULL

    UNION ALL

    SELECT 'duplicate shipment IDs', COUNT(*)
    FROM (
        SELECT shipment_id
        FROM staging.shipments
        GROUP BY shipment_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid shipment orders', COUNT(*)
    FROM staging.shipments s
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.orders o
        WHERE o.order_id = s.order_id
    )

    UNION ALL

    SELECT 'invalid shipment statuses', COUNT(*)
    FROM staging.shipments
    WHERE shipment_status NOT IN (
        'pending', 'shipped', 'in_transit',
        'delivered', 'cancelled', 'exception'
    ) OR shipment_status IS NULL

    UNION ALL

    SELECT 'invalid shipment costs', COUNT(*)
    FROM staging.shipments
    WHERE shipping_cost < 0

    UNION ALL

    SELECT 'invalid shipment timestamps', COUNT(*)
    FROM staging.shipments
    WHERE shipped_at IS NULL
       OR estimated_delivery_at IS NULL
       OR estimated_delivery_at <= shipped_at
       OR (
           shipment_status = 'delivered'
           AND (
               delivered_at IS NULL
               OR delivered_at <= shipped_at
           )
       )
       OR (
           shipment_status = 'in_transit'
           AND delivered_at IS NOT NULL
       )

    UNION ALL

    SELECT 'missing inventory required values', COUNT(*)
    FROM staging.inventory
    WHERE inventory_id IS NULL
       OR product_id IS NULL
       OR warehouse_code IS NULL
       OR quantity_on_hand IS NULL
       OR quantity_reserved IS NULL
       OR reorder_level IS NULL
       OR snapshot_at IS NULL

    UNION ALL

    SELECT 'duplicate inventory IDs', COUNT(*)
    FROM (
        SELECT inventory_id
        FROM staging.inventory
        GROUP BY inventory_id
        HAVING COUNT(*) > 1
    ) d

    UNION ALL

    SELECT 'invalid inventory products', COUNT(*)
    FROM staging.inventory i
    WHERE NOT EXISTS (
        SELECT 1
        FROM staging.products p
        WHERE p.product_id = i.product_id
    )

    UNION ALL

    SELECT 'invalid inventory quantities', COUNT(*)
    FROM staging.inventory
    WHERE quantity_on_hand < 0
       OR quantity_reserved < 0
       OR reorder_level < 0
       OR quantity_reserved > quantity_on_hand

    UNION ALL

    SELECT 'duplicate inventory snapshots', COUNT(*)
    FROM (
        SELECT product_id, warehouse_code, snapshot_at
        FROM staging.inventory
        GROUP BY product_id, warehouse_code, snapshot_at
        HAVING COUNT(*) > 1
    ) d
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
