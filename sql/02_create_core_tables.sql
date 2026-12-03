CREATE SCHEMA IF NOT EXISTS core;

CREATE TABLE IF NOT EXISTS core.categories (
    category_id INTEGER PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS core.customers (
    customer_id BIGINT PRIMARY KEY,
    email VARCHAR(254) NOT NULL UNIQUE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    city VARCHAR(100),
    country_code CHAR(2),
    created_at TIMESTAMPTZ NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS core.products (
    product_id BIGINT PRIMARY KEY,
    sku VARCHAR(50) NOT NULL UNIQUE,
    product_name VARCHAR(200) NOT NULL,
    category_id INTEGER NOT NULL REFERENCES core.categories(category_id),
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    unit_cost NUMERIC(12,2) NOT NULL CHECK (unit_cost >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS core.orders (
    order_id BIGINT PRIMARY KEY,
    order_number VARCHAR(40) NOT NULL UNIQUE,
    customer_id BIGINT NOT NULL REFERENCES core.customers(customer_id),
    order_ts TIMESTAMPTZ NOT NULL,
    order_status VARCHAR(20) NOT NULL CHECK (
        order_status IN (
            'pending', 'confirmed', 'shipped',
            'delivered', 'cancelled', 'returned'
        )
    ),
    currency_code CHAR(3) NOT NULL,
    shipping_country CHAR(2),
    updated_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE IF NOT EXISTS core.order_items (
    order_item_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES core.orders(order_id),
    product_id BIGINT NOT NULL REFERENCES core.products(product_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0
        CHECK (discount_amount >= 0),
    created_at TIMESTAMPTZ NOT NULL,
    CHECK (discount_amount <= quantity * unit_price)
);

CREATE TABLE IF NOT EXISTS core.payments (
    payment_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES core.orders(order_id),
    payment_ts TIMESTAMPTZ,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) NOT NULL CHECK (
        payment_status IN (
            'initiated', 'successful', 'failed',
            'pending', 'refunded'
        )
    ),
    amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    transaction_reference VARCHAR(100) UNIQUE
);

CREATE TABLE IF NOT EXISTS core.shipments (
    shipment_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL REFERENCES core.orders(order_id),
    carrier VARCHAR(60),
    shipped_at TIMESTAMPTZ NOT NULL,
    estimated_delivery_at TIMESTAMPTZ NOT NULL,
    delivered_at TIMESTAMPTZ,
    shipment_status VARCHAR(20) NOT NULL,
    shipping_cost NUMERIC(12,2) NOT NULL DEFAULT 0
        CHECK (shipping_cost >= 0)
);

CREATE TABLE IF NOT EXISTS core.inventory (
    inventory_id BIGINT PRIMARY KEY,
    product_id BIGINT NOT NULL REFERENCES core.products(product_id),
    warehouse_code VARCHAR(30) NOT NULL,
    quantity_on_hand INTEGER NOT NULL CHECK (quantity_on_hand >= 0),
    quantity_reserved INTEGER NOT NULL CHECK (quantity_reserved >= 0),
    reorder_level INTEGER NOT NULL CHECK (reorder_level >= 0),
    snapshot_at TIMESTAMPTZ NOT NULL,
    UNIQUE (product_id, warehouse_code, snapshot_at),
    CHECK (quantity_reserved <= quantity_on_hand)
);
