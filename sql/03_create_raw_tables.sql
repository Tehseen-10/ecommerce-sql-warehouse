
CREATE SCHEMA IF NOT EXISTS raw;


CREATE TABLE IF NOT EXISTS raw.categories (
    category_id TEXT,
    category_name TEXT
);


CREATE TABLE IF NOT EXISTS raw.customers (
    customer_id TEXT,
    email TEXT,
    first_name TEXT,
    last_name TEXT,
    city TEXT,
    country_code TEXT,
    created_at TEXT,
    is_active TEXT
);


CREATE TABLE IF NOT EXISTS raw.products (
    product_id TEXT,
    sku TEXT,
    product_name TEXT,
    category_id TEXT,
    unit_price TEXT,
    unit_cost TEXT,
    is_active TEXT,
    created_at TEXT
);


CREATE TABLE IF NOT EXISTS raw.orders (
    order_id TEXT,
    order_number TEXT,
    customer_id TEXT,
    order_ts TEXT,
    order_status TEXT,
    currency_code TEXT,
    shipping_country TEXT,
    updated_at TEXT
);


CREATE TABLE IF NOT EXISTS raw.order_items (
    order_item_id TEXT,
    order_id TEXT,
    product_id TEXT,
    quantity TEXT,
    unit_price TEXT,
    discount_amount TEXT,
    created_at TEXT
);


CREATE TABLE IF NOT EXISTS raw.payments (
    payment_id TEXT,
    order_id TEXT,
    payment_ts TEXT,
    payment_method TEXT,
    payment_status TEXT,
    amount TEXT,
    transaction_reference TEXT
);


CREATE TABLE IF NOT EXISTS raw.shipments (
    shipment_id TEXT,
    order_id TEXT,
    carrier TEXT,
    shipped_at TEXT,
    estimated_delivery_at TEXT,
    delivered_at TEXT,
    shipment_status TEXT,
    shipping_cost TEXT
);


CREATE TABLE IF NOT EXISTS raw.inventory (
    inventory_id TEXT,
    product_id TEXT,
    warehouse_code TEXT,
    quantity_on_hand TEXT,
    quantity_reserved TEXT,
    reorder_level TEXT,
    snapshot_at TEXT
);
