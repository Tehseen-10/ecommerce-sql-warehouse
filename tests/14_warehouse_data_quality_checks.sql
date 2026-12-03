CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS audit.data_quality_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS audit.data_quality_results (
    result_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id BIGINT NOT NULL REFERENCES audit.data_quality_runs(run_id),
    check_name TEXT NOT NULL,
    description TEXT NOT NULL,
    failed_records BIGINT NOT NULL,
    test_status TEXT NOT NULL CHECK (test_status IN ('passed', 'failed'))
);

DO $$
DECLARE
    v_run_id BIGINT;
BEGIN
    INSERT INTO audit.data_quality_runs DEFAULT VALUES
    RETURNING run_id INTO v_run_id;

    WITH check_results AS (
        SELECT
            'duplicate_product_skus' AS check_name,
            'Product SKUs must be unique' AS description,
            COUNT(*)::BIGINT AS failed_records
        FROM (
            SELECT sku
            FROM core.products
            GROUP BY sku
            HAVING COUNT(*) > 1
        ) duplicates

        UNION ALL

        SELECT
            'duplicate_order_numbers',
            'Order numbers must be unique',
            COUNT(*)::BIGINT
        FROM (
            SELECT order_number
            FROM core.orders
            GROUP BY order_number
            HAVING COUNT(*) > 1
        ) duplicates

        UNION ALL

        SELECT
            'orphan_orders_customers',
            'Orders must reference existing customers',
            COUNT(*)::BIGINT
        FROM core.orders o
        LEFT JOIN core.customers c ON c.customer_id = o.customer_id
        WHERE c.customer_id IS NULL

        UNION ALL

        SELECT
            'orphan_order_items_orders',
            'Order items must reference existing orders',
            COUNT(*)::BIGINT
        FROM core.order_items oi
        LEFT JOIN core.orders o ON o.order_id = oi.order_id
        WHERE o.order_id IS NULL

        UNION ALL

        SELECT
            'orphan_order_items_products',
            'Order items must reference existing products',
            COUNT(*)::BIGINT
        FROM core.order_items oi
        LEFT JOIN core.products p ON p.product_id = oi.product_id
        WHERE p.product_id IS NULL

        UNION ALL

        SELECT
            'orphan_products_categories',
            'Products must reference existing categories',
            COUNT(*)::BIGINT
        FROM core.products p
        LEFT JOIN core.categories c ON c.category_id = p.category_id
        WHERE c.category_id IS NULL

        UNION ALL

        SELECT
            'invalid_order_statuses',
            'Order statuses must be approved values',
            COUNT(*)::BIGINT
        FROM core.orders
        WHERE order_status IS NULL
           OR order_status NOT IN ('pending', 'confirmed', 'shipped', 'delivered', 'cancelled', 'returned')

        UNION ALL

        SELECT
            'invalid_payment_statuses',
            'Payment statuses must be approved values',
            COUNT(*)::BIGINT
        FROM core.payments
        WHERE payment_status IS NULL
           OR payment_status NOT IN ('initiated', 'successful', 'failed', 'pending', 'refunded')

        UNION ALL

        SELECT
            'negative_inventory_quantities',
            'Inventory quantities must not be negative',
            COUNT(*)::BIGINT
        FROM core.inventory
        WHERE quantity_on_hand < 0
           OR quantity_reserved < 0
           OR reorder_level < 0
           OR quantity_reserved > quantity_on_hand

        UNION ALL

        SELECT
            'invalid_order_item_amounts',
            'Order item quantities and amounts must be valid',
            COUNT(*)::BIGINT
        FROM core.order_items
        WHERE quantity <= 0
           OR unit_price < 0
           OR discount_amount < 0
           OR discount_amount > quantity * unit_price

        UNION ALL

        SELECT
            'negative_payment_amounts',
            'Payment amounts must not be negative',
            COUNT(*)::BIGINT
        FROM core.payments
        WHERE amount < 0

        UNION ALL

        SELECT
            'negative_shipment_costs',
            'Shipment costs must not be negative',
            COUNT(*)::BIGINT
        FROM core.shipments
        WHERE shipping_cost < 0

        UNION ALL

        SELECT
            'orphan_shipments_orders',
            'Shipments must reference existing orders',
            COUNT(*)::BIGINT
        FROM core.shipments s
        LEFT JOIN core.orders o ON o.order_id = s.order_id
        WHERE o.order_id IS NULL

        UNION ALL

        SELECT
            'orphan_inventory_products',
            'Inventory must reference existing products',
            COUNT(*)::BIGINT
        FROM core.inventory i
        LEFT JOIN core.products p ON p.product_id = i.product_id
        WHERE p.product_id IS NULL

        UNION ALL

        SELECT
            'fact_order_item_reconciliation',
            'Net amount must equal gross amount minus discount',
            COUNT(*)::BIGINT
        FROM mart.fact_order_item
        WHERE ABS(net_amount - (gross_amount - discount_amount)) > 0.01
    )
    INSERT INTO audit.data_quality_results (
        run_id,
        check_name,
        description,
        failed_records,
        test_status
    )
    SELECT
        v_run_id,
        check_name,
        description,
        failed_records,
        CASE WHEN failed_records = 0 THEN 'passed' ELSE 'failed' END
    FROM check_results;
END $$;

SELECT
    r.run_id,
    r.executed_at,
    q.check_name,
    q.description,
    q.failed_records,
    q.test_status
FROM audit.data_quality_runs r
JOIN audit.data_quality_results q USING (run_id)
WHERE r.run_id = (SELECT MAX(run_id) FROM audit.data_quality_runs)
ORDER BY q.check_name;
