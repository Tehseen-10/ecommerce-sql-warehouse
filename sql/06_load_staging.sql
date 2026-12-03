BEGIN;

TRUNCATE TABLE
    staging.categories,
    staging.customers,
    staging.products,
    staging.orders,
    staging.order_items,
    staging.payments,
    staging.shipments,
    staging.inventory;

INSERT INTO staging.categories (
    category_id,
    category_name
)
SELECT
    NULLIF(BTRIM(category_id), '')::INTEGER,
    NULLIF(BTRIM(category_name), '')
FROM raw.categories;

INSERT INTO staging.customers (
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
    NULLIF(BTRIM(customer_id), '')::BIGINT,
    LOWER(NULLIF(BTRIM(email), '')),
    NULLIF(BTRIM(first_name), ''),
    NULLIF(BTRIM(last_name), ''),
    NULLIF(BTRIM(city), ''),
    NULLIF(BTRIM(country_code), '')::CHAR(2),
    NULLIF(BTRIM(created_at), '')::TIMESTAMPTZ,
    NULLIF(BTRIM(is_active), '')::BOOLEAN
FROM raw.customers;

INSERT INTO staging.products (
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
    NULLIF(BTRIM(product_id), '')::BIGINT,
    NULLIF(BTRIM(sku), ''),
    NULLIF(BTRIM(product_name), ''),
    NULLIF(BTRIM(category_id), '')::INTEGER,
    NULLIF(BTRIM(unit_price), '')::NUMERIC,
    NULLIF(BTRIM(unit_cost), '')::NUMERIC,
    NULLIF(BTRIM(is_active), '')::BOOLEAN,
    NULLIF(BTRIM(created_at), '')::TIMESTAMPTZ
FROM raw.products;

INSERT INTO staging.orders (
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
    NULLIF(BTRIM(order_id), '')::BIGINT,
    NULLIF(BTRIM(order_number), ''),
    NULLIF(BTRIM(customer_id), '')::BIGINT,
    NULLIF(BTRIM(order_ts), '')::TIMESTAMPTZ,
    LOWER(NULLIF(BTRIM(order_status), '')),
    NULLIF(BTRIM(currency_code), '')::CHAR(3),
    NULLIF(BTRIM(shipping_country), '')::CHAR(2),
    NULLIF(BTRIM(updated_at), '')::TIMESTAMPTZ
FROM raw.orders;

INSERT INTO staging.order_items (
    order_item_id,
    order_id,
    product_id,
    quantity,
    unit_price,
    discount_amount,
    created_at
)
SELECT
    NULLIF(BTRIM(order_item_id), '')::BIGINT,
    NULLIF(BTRIM(order_id), '')::BIGINT,
    NULLIF(BTRIM(product_id), '')::BIGINT,
    NULLIF(BTRIM(quantity), '')::INTEGER,
    NULLIF(BTRIM(unit_price), '')::NUMERIC,
    NULLIF(BTRIM(discount_amount), '')::NUMERIC,
    NULLIF(BTRIM(created_at), '')::TIMESTAMPTZ
FROM raw.order_items;

INSERT INTO staging.payments (
    payment_id,
    order_id,
    payment_ts,
    payment_method,
    payment_status,
    amount,
    transaction_reference
)
SELECT
    NULLIF(BTRIM(payment_id), '')::BIGINT,
    NULLIF(BTRIM(order_id), '')::BIGINT,
    NULLIF(BTRIM(payment_ts), '')::TIMESTAMPTZ,
    LOWER(NULLIF(BTRIM(payment_method), '')),
    LOWER(NULLIF(BTRIM(payment_status), '')),
    NULLIF(BTRIM(amount), '')::NUMERIC,
    NULLIF(BTRIM(transaction_reference), '')
FROM raw.payments;

INSERT INTO staging.shipments (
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
    NULLIF(BTRIM(shipment_id), '')::BIGINT,
    NULLIF(BTRIM(order_id), '')::BIGINT,
    NULLIF(BTRIM(carrier), ''),
    NULLIF(BTRIM(shipped_at), '')::TIMESTAMPTZ,
    NULLIF(BTRIM(estimated_delivery_at), '')::TIMESTAMPTZ,
    NULLIF(BTRIM(delivered_at), '')::TIMESTAMPTZ,
    LOWER(NULLIF(BTRIM(shipment_status), '')),
    NULLIF(BTRIM(shipping_cost), '')::NUMERIC
FROM raw.shipments;

INSERT INTO staging.inventory (
    inventory_id,
    product_id,
    warehouse_code,
    quantity_on_hand,
    quantity_reserved,
    reorder_level,
    snapshot_at
)
SELECT
    NULLIF(BTRIM(inventory_id), '')::BIGINT,
    NULLIF(BTRIM(product_id), '')::BIGINT,
    NULLIF(BTRIM(warehouse_code), ''),
    NULLIF(BTRIM(quantity_on_hand), '')::INTEGER,
    NULLIF(BTRIM(quantity_reserved), '')::INTEGER,
    NULLIF(BTRIM(reorder_level), '')::INTEGER,
    NULLIF(BTRIM(snapshot_at), '')::TIMESTAMPTZ
FROM raw.inventory;

COMMIT;
