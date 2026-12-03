
CREATE SCHEMA IF NOT EXISTS mart;


CREATE TABLE IF NOT EXISTS mart.dim_customer (
    customer_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id BIGINT NOT NULL UNIQUE,
    email VARCHAR(254) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    city VARCHAR(100),
    country_code CHAR(2),
    created_at TIMESTAMPTZ NOT NULL,
    is_active BOOLEAN NOT NULL
);


CREATE TABLE IF NOT EXISTS mart.dim_product (
    product_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id BIGINT NOT NULL UNIQUE,
    sku VARCHAR(50) NOT NULL,
    product_name VARCHAR(200) NOT NULL,
    category_id INTEGER NOT NULL,
    category_name VARCHAR(100) NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL,
    unit_cost NUMERIC(12,2) NOT NULL,
    is_active BOOLEAN NOT NULL,
    created_at TIMESTAMPTZ NOT NULL
);


CREATE TABLE IF NOT EXISTS mart.dim_date (
    date_key INTEGER PRIMARY KEY,
    full_date DATE NOT NULL UNIQUE,
    calendar_year SMALLINT NOT NULL,
    quarter_of_year SMALLINT NOT NULL,
    month_number SMALLINT NOT NULL,
    month_name VARCHAR(9) NOT NULL,
    day_of_month SMALLINT NOT NULL,
    day_of_week SMALLINT NOT NULL,
    day_name VARCHAR(9) NOT NULL,
    is_weekend BOOLEAN NOT NULL,
    CHECK (quarter_of_year BETWEEN 1 AND 4),
    CHECK (month_number BETWEEN 1 AND 12),
    CHECK (day_of_month BETWEEN 1 AND 31),
    CHECK (day_of_week BETWEEN 1 AND 7)
);


CREATE TABLE IF NOT EXISTS mart.fact_order_item (
    order_item_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    order_number VARCHAR(40) NOT NULL,
    customer_key BIGINT NOT NULL
        REFERENCES mart.dim_customer(customer_key),
    product_key BIGINT NOT NULL
        REFERENCES mart.dim_product(product_key),
    order_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    order_status VARCHAR(20) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    gross_amount NUMERIC(14,2) NOT NULL,
    discount_amount NUMERIC(14,2) NOT NULL,
    net_amount NUMERIC(14,2) NOT NULL,
    total_cost NUMERIC(14,2) NOT NULL,
    estimated_gross_profit NUMERIC(14,2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    CHECK (discount_amount >= 0),
    CHECK (discount_amount <= gross_amount),
    CHECK (net_amount = gross_amount - discount_amount)
);


CREATE TABLE IF NOT EXISTS mart.fact_payment (
    payment_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    order_number VARCHAR(40) NOT NULL,
    customer_key BIGINT NOT NULL
        REFERENCES mart.dim_customer(customer_key),
    order_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    payment_date_key INTEGER
        REFERENCES mart.dim_date(date_key),
    payment_ts TIMESTAMPTZ,
    payment_method VARCHAR(30) NOT NULL,
    payment_status VARCHAR(20) NOT NULL,
    amount NUMERIC(14,2) NOT NULL CHECK (amount >= 0),
    transaction_reference VARCHAR(100) UNIQUE
);


CREATE TABLE IF NOT EXISTS mart.fact_shipment (
    shipment_id BIGINT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    order_number VARCHAR(40) NOT NULL,
    customer_key BIGINT NOT NULL
        REFERENCES mart.dim_customer(customer_key),
    order_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    shipped_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    estimated_delivery_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    delivered_date_key INTEGER
        REFERENCES mart.dim_date(date_key),
    shipped_at TIMESTAMPTZ NOT NULL,
    estimated_delivery_at TIMESTAMPTZ NOT NULL,
    delivered_at TIMESTAMPTZ,
    carrier VARCHAR(60),
    shipment_status VARCHAR(20) NOT NULL,
    shipping_cost NUMERIC(12,2) NOT NULL
        CHECK (shipping_cost >= 0)
);


CREATE TABLE IF NOT EXISTS mart.fact_inventory_snapshot (
    inventory_id BIGINT PRIMARY KEY,
    product_key BIGINT NOT NULL
        REFERENCES mart.dim_product(product_key),
    snapshot_date_key INTEGER NOT NULL
        REFERENCES mart.dim_date(date_key),
    warehouse_code VARCHAR(30) NOT NULL,
    quantity_on_hand INTEGER NOT NULL,
    quantity_reserved INTEGER NOT NULL,
    reorder_level INTEGER NOT NULL,
    CHECK (quantity_on_hand >= 0),
    CHECK (quantity_reserved >= 0),
    CHECK (reorder_level >= 0),
    CHECK (quantity_reserved <= quantity_on_hand),
    UNIQUE (product_key, warehouse_code, snapshot_date_key)
);
