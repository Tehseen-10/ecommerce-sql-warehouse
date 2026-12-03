
BEGIN;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM core.categories)
       OR EXISTS (SELECT 1 FROM core.customers)
       OR EXISTS (SELECT 1 FROM core.products)
       OR EXISTS (SELECT 1 FROM core.orders)
       OR EXISTS (SELECT 1 FROM core.order_items)
       OR EXISTS (SELECT 1 FROM core.payments)
       OR EXISTS (SELECT 1 FROM core.shipments)
       OR EXISTS (SELECT 1 FROM core.inventory)
    THEN
        RAISE EXCEPTION
            'Core tables already contain data. Stopping to prevent duplicate loading.';
    END IF;
END $$;


INSERT INTO core.categories (
    category_id,
    category_name
)
SELECT
    category_id,
    category_name
FROM staging.categories;


INSERT INTO core.customers (
    customer_id,
    email,
    first_name,
    last_name,
    city,
    country_code,
    created_at,
    is_active
)
SELECT
    customer_id,
    email,
    first_name,
    last_name,
    city,
    country_code,
    created_at,
    is_active
FROM staging.customers;


INSERT INTO core.products (
    product_id,
    sku,
    product_name,
    category_id,
    unit_price,
    unit_cost,
    is_active,
    created_at
)
SELECT
    product_id,
    sku,
    product_name,
    category_id,
    unit_price,
    unit_cost,
    is_active,
    created_at
FROM staging.products;


INSERT INTO core.orders (
    order_id,
    order_number,
    customer_id,
    order_ts,
    order_status,
    currency_code,
    shipping_country,
    updated_at
)
SELECT
    order_id,
    order_number,
    customer_id,
    order_ts,
    order_status,
    currency_code,
    shipping_country,
    updated_at
FROM staging.orders;


INSERT INTO core.order_items (
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_amount,
    created_at
)
SELECT
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_amount,
    created_at
FROM staging.order_items;


INSERT INTO core.payments (
    payment_id,
    order_id,
    payment_ts,
    payment_method,
    payment_status,
    amount,
    transaction_reference
)
SELECT
    payment_id,
    order_id,
    payment_ts,
    payment_method,
    payment_status,
    amount,
    transaction_reference
FROM staging.payments;


INSERT INTO core.shipments (
    shipment_id,
    order_id,
    carrier,
    shipped_at,
    estimated_delivery_at,
    delivered_at,
    shipment_status,
    shipping_cost
)
SELECT
    shipment_id,
    order_id,
    carrier,
    shipped_at,
    estimated_delivery_at,
    delivered_at,
    shipment_status,
    shipping_cost
FROM staging.shipments;


INSERT INTO core.inventory (
    inventory_id,
    product_id,
    warehouse_code,
    quantity_on_hand,
    quantity_reserved,
    reorder_level,
    snapshot_at
)
SELECT
    inventory_id,
    product_id,
    warehouse_code,
    quantity_on_hand,
    quantity_reserved,
    reorder_level,
    snapshot_at
FROM staging.inventory;


COMMIT;


SELECT 'categories' AS table_name, COUNT(*) AS total_records FROM core.categories
UNION ALL
SELECT 'customers', COUNT(*) FROM core.customers
UNION ALL
SELECT 'products', COUNT(*) FROM core.products
UNION ALL
SELECT 'orders', COUNT(*) FROM core.orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM core.order_items
UNION ALL
SELECT 'payments', COUNT(*) FROM core.payments
UNION ALL
SELECT 'shipments', COUNT(*) FROM core.shipments
UNION ALL
SELECT 'inventory', COUNT(*) FROM core.inventory
ORDER BY table_name;
