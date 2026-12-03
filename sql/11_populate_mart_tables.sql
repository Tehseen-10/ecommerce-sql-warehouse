
BEGIN;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM mart.dim_customer)
       OR EXISTS (SELECT 1 FROM mart.dim_product)
       OR EXISTS (SELECT 1 FROM mart.dim_date)
       OR EXISTS (SELECT 1 FROM mart.fact_order_item)
       OR EXISTS (SELECT 1 FROM mart.fact_payment)
       OR EXISTS (SELECT 1 FROM mart.fact_shipment)
       OR EXISTS (SELECT 1 FROM mart.fact_inventory_snapshot)
    THEN
        RAISE EXCEPTION
            'MART tables already contain data. Loading stopped to prevent duplicates.';
    END IF;
END $$;


INSERT INTO mart.dim_customer (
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
FROM core.customers;


INSERT INTO mart.dim_product (
    product_id,
    sku,
    product_name,
    category_id,
    category_name,
    unit_price,
    unit_cost,
    is_active,
    created_at
)
SELECT
    p.product_id,
    p.sku,
    p.product_name,
    p.category_id,
    c.category_name,
    p.unit_price,
    p.unit_cost,
    p.is_active,
    p.created_at
FROM core.products p
JOIN core.categories c
    ON p.category_id = c.category_id;


WITH source_dates AS (

    SELECT (order_ts AT TIME ZONE 'UTC')::DATE AS event_date
    FROM core.orders

    UNION ALL

    SELECT (payment_ts AT TIME ZONE 'UTC')::DATE
    FROM core.payments
    WHERE payment_ts IS NOT NULL

    UNION ALL

    SELECT (shipped_at AT TIME ZONE 'UTC')::DATE
    FROM core.shipments

    UNION ALL

    SELECT (estimated_delivery_at AT TIME ZONE 'UTC')::DATE
    FROM core.shipments

    UNION ALL

    SELECT (delivered_at AT TIME ZONE 'UTC')::DATE
    FROM core.shipments
    WHERE delivered_at IS NOT NULL

    UNION ALL

    SELECT (snapshot_at AT TIME ZONE 'UTC')::DATE
    FROM core.inventory
),

date_bounds AS (
    SELECT
        MIN(event_date) AS min_date,
        MAX(event_date) AS max_date
    FROM source_dates
)

INSERT INTO mart.dim_date (
    date_key,
    full_date,
    calendar_year,
    quarter_of_year,
    month_number,
    month_name,
    day_of_month,
    day_of_week,
    day_name,
    is_weekend
)
SELECT
    TO_CHAR(g.calendar_timestamp::DATE, 'YYYYMMDD')::INTEGER,
    g.calendar_timestamp::DATE,
    EXTRACT(YEAR FROM g.calendar_timestamp)::SMALLINT,
    EXTRACT(QUARTER FROM g.calendar_timestamp)::SMALLINT,
    EXTRACT(MONTH FROM g.calendar_timestamp)::SMALLINT,
    TO_CHAR(g.calendar_timestamp, 'FMMonth'),
    EXTRACT(DAY FROM g.calendar_timestamp)::SMALLINT,
    EXTRACT(ISODOW FROM g.calendar_timestamp)::SMALLINT,
    TO_CHAR(g.calendar_timestamp, 'FMDay'),
    EXTRACT(ISODOW FROM g.calendar_timestamp) IN (6, 7)
FROM date_bounds b
CROSS JOIN LATERAL generate_series(
    b.min_date::TIMESTAMP,
    b.max_date::TIMESTAMP,
    INTERVAL '1 day'
) AS g(calendar_timestamp);


INSERT INTO mart.fact_order_item (
    order_item_id,
    order_id,
    order_number,
    customer_key,
    product_key,
    order_date_key,
    order_status,
    quantity,
    unit_price,
    gross_amount,
    discount_amount,
    net_amount,
    total_cost,
    estimated_gross_profit,
    created_at
)
SELECT
    oi.order_item_id,
    oi.order_id,
    o.order_number,
    dc.customer_key,
    dp.product_key,
    dd.date_key,
    o.order_status,
    oi.quantity,
    oi.unit_price,
    ROUND(oi.quantity * oi.unit_price, 2),
    oi.discount_amount,
    ROUND(
        oi.quantity * oi.unit_price - oi.discount_amount,
        2
    ),
    ROUND(oi.quantity * p.unit_cost, 2),
    ROUND(
        oi.quantity * oi.unit_price
        - oi.discount_amount
        - oi.quantity * p.unit_cost,
        2
    ),
    oi.created_at
FROM core.order_items oi
JOIN core.orders o
    ON oi.order_id = o.order_id
JOIN mart.dim_customer dc
    ON o.customer_id = dc.customer_id
JOIN core.products p
    ON oi.product_id = p.product_id
JOIN mart.dim_product dp
    ON p.product_id = dp.product_id
JOIN mart.dim_date dd
    ON dd.full_date = (o.order_ts AT TIME ZONE 'UTC')::DATE;


INSERT INTO mart.fact_payment (
    payment_id,
    order_id,
    order_number,
    customer_key,
    order_date_key,
    payment_date_key,
    payment_ts,
    payment_method,
    payment_status,
    amount,
    transaction_reference
)
SELECT
    p.payment_id,
    p.order_id,
    o.order_number,
    dc.customer_key,
    od.date_key,
    pd.date_key,
    p.payment_ts,
    p.payment_method,
    p.payment_status,
    p.amount,
    p.transaction_reference
FROM core.payments p
JOIN core.orders o
    ON p.order_id = o.order_id
JOIN mart.dim_customer dc
    ON o.customer_id = dc.customer_id
JOIN mart.dim_date od
    ON od.full_date = (o.order_ts AT TIME ZONE 'UTC')::DATE
LEFT JOIN mart.dim_date pd
    ON pd.full_date = (p.payment_ts AT TIME ZONE 'UTC')::DATE;


INSERT INTO mart.fact_shipment (
    shipment_id,
    order_id,
    order_number,
    customer_key,
    order_date_key,
    shipped_date_key,
    estimated_delivery_date_key,
    delivered_date_key,
    shipped_at,
    estimated_delivery_at,
    delivered_at,
    carrier,
    shipment_status,
    shipping_cost
)
SELECT
    s.shipment_id,
    s.order_id,
    o.order_number,
    dc.customer_key,
    od.date_key,
    sd.date_key,
    ed.date_key,
    dd.date_key,
    s.shipped_at,
    s.estimated_delivery_at,
    s.delivered_at,
    s.carrier,
    s.shipment_status,
    s.shipping_cost
FROM core.shipments s
JOIN core.orders o
    ON s.order_id = o.order_id
JOIN mart.dim_customer dc
    ON o.customer_id = dc.customer_id
JOIN mart.dim_date od
    ON od.full_date = (o.order_ts AT TIME ZONE 'UTC')::DATE
JOIN mart.dim_date sd
    ON sd.full_date = (s.shipped_at AT TIME ZONE 'UTC')::DATE
JOIN mart.dim_date ed
    ON ed.full_date = (s.estimated_delivery_at AT TIME ZONE 'UTC')::DATE
LEFT JOIN mart.dim_date dd
    ON dd.full_date = (s.delivered_at AT TIME ZONE 'UTC')::DATE;


INSERT INTO mart.fact_inventory_snapshot (
    inventory_id,
    product_key,
    snapshot_date_key,
    warehouse_code,
    quantity_on_hand,
    quantity_reserved,
    reorder_level
)
SELECT
    i.inventory_id,
    dp.product_key,
    dd.date_key,
    i.warehouse_code,
    i.quantity_on_hand,
    i.quantity_reserved,
    i.reorder_level
FROM core.inventory i
JOIN mart.dim_product dp
    ON i.product_id = dp.product_id
JOIN mart.dim_date dd
    ON dd.full_date = (i.snapshot_at AT TIME ZONE 'UTC')::DATE;


COMMIT;


SELECT 'dim_customer' AS table_name, COUNT(*) AS total_records FROM mart.dim_customer
UNION ALL
SELECT 'dim_product', COUNT(*) FROM mart.dim_product
UNION ALL
SELECT 'dim_date', COUNT(*) FROM mart.dim_date
UNION ALL
SELECT 'fact_order_item', COUNT(*) FROM mart.fact_order_item
UNION ALL
SELECT 'fact_payment', COUNT(*) FROM mart.fact_payment
UNION ALL
SELECT 'fact_shipment', COUNT(*) FROM mart.fact_shipment
UNION ALL
SELECT 'fact_inventory_snapshot', COUNT(*) FROM mart.fact_inventory_snapshot
ORDER BY table_name;
