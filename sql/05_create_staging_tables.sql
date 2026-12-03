
CREATE SCHEMA IF NOT EXISTS staging;


CREATE TABLE IF NOT EXISTS staging.categories (
    category_id INTEGER,
    category_name VARCHAR
);


CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id BIGINT,
    email VARCHAR,
    first_name VARCHAR,
    last_name VARCHAR,
    city VARCHAR,
    country_code CHAR(2),
    created_at TIMESTAMPTZ,
    is_active BOOLEAN
);


CREATE TABLE IF NOT EXISTS staging.products (
    product_id BIGINT,
    sku VARCHAR,
    product_name VARCHAR,
    category_id INTEGER,
    unit_price NUMERIC,
    unit_cost NUMERIC,
    is_active BOOLEAN,
    created_at TIMESTAMPTZ
);


CREATE TABLE IF NOT EXISTS staging.orders (
    order_id BIGINT,
    order_number VARCHAR,
    customer_id BIGINT,
    order_ts TIMESTAMPTZ,
    order_status VARCHAR,
    currency_code CHAR(3),
    shipping_country CHAR(2),
    updated_at TIMESTAMPTZ
);


CREATE TABLE IF NOT EXISTS staging.order_items (
    order_item_id BIGINT,
    order_id BIGINT,
    product_id BIGINT,
    quantity INTEGER,
    unit_price NUMERIC,
    discount_amount NUMERIC,
    created_at TIMESTAMPTZ
);


CREATE TABLE IF NOT EXISTS staging.payments (
    payment_id BIGINT,
    order_id BIGINT,
    payment_ts TIMESTAMPTZ,
    payment_method VARCHAR,
    payment_status VARCHAR,
    amount NUMERIC,
    transaction_reference VARCHAR
);


CREATE TABLE IF NOT EXISTS staging.shipments (
    shipment_id BIGINT,
    order_id BIGINT,
    carrier VARCHAR,
    shipped_at TIMESTAMPTZ,
    estimated_delivery_at TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    shipment_status VARCHAR,
    shipping_cost NUMERIC
);


CREATE TABLE IF NOT EXISTS staging.inventory (
    inventory_id BIGINT,
    product_id BIGINT,
    warehouse_code VARCHAR,
    quantity_on_hand INTEGER,
    quantity_reserved INTEGER,
    reorder_level INTEGER,
    snapshot_at TIMESTAMPTZ
);
