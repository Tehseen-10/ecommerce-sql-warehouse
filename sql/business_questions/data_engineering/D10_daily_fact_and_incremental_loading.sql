CREATE TABLE IF NOT EXISTS mart.fact_daily_sales (
    date_key INTEGER PRIMARY KEY
        REFERENCES mart.dim_date(date_key),

    total_orders BIGINT NOT NULL DEFAULT 0,
    total_order_items BIGINT NOT NULL DEFAULT 0,
    total_quantity BIGINT NOT NULL DEFAULT 0,

    gross_sales NUMERIC(18,2) NOT NULL DEFAULT 0,
    total_discounts NUMERIC(18,2) NOT NULL DEFAULT 0,
    net_sales NUMERIC(18,2) NOT NULL DEFAULT 0,
    total_cost NUMERIC(18,2) NOT NULL DEFAULT 0,
    gross_profit NUMERIC(18,2) NOT NULL DEFAULT 0,

    refreshed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);


CREATE TABLE IF NOT EXISTS audit.etl_watermarks (
    process_name TEXT PRIMARY KEY,
    last_order_item_id BIGINT NOT NULL DEFAULT 0,
    last_loaded_at TIMESTAMPTZ
);


INSERT INTO audit.etl_watermarks (
    process_name,
    last_order_item_id
)
VALUES (
    'fact_daily_sales',
    0
)
ON CONFLICT (process_name) DO NOTHING;


CREATE OR REPLACE PROCEDURE mart.load_fact_daily_sales_incrementally()

LANGUAGE plpgsql

AS $$

DECLARE
    v_last_order_item_id BIGINT;
    v_new_max_order_item_id BIGINT;

BEGIN

    SELECT last_order_item_id
    INTO v_last_order_item_id

    FROM audit.etl_watermarks

    WHERE process_name = 'fact_daily_sales'

    FOR UPDATE;


    SELECT COALESCE(
        MAX(order_item_id),
        v_last_order_item_id
    )
    INTO v_new_max_order_item_id

    FROM mart.fact_order_item;


    IF v_new_max_order_item_id > v_last_order_item_id THEN

        INSERT INTO mart.fact_daily_sales (
            date_key,
            total_orders,
            total_order_items,
            total_quantity,
            gross_sales,
            total_discounts,
            net_sales,
            total_cost,
            gross_profit,
            refreshed_at
        )

        SELECT
            f.order_date_key,
            COUNT(DISTINCT f.order_id),
            COUNT(*),
            SUM(f.quantity),
            SUM(f.gross_amount),
            SUM(f.discount_amount),
            SUM(f.net_amount),
            SUM(f.total_cost),
            SUM(f.estimated_gross_profit),
            CURRENT_TIMESTAMP

        FROM mart.fact_order_item f

        WHERE f.order_date_key IN (
            SELECT DISTINCT new_rows.order_date_key

            FROM mart.fact_order_item new_rows

            WHERE new_rows.order_item_id > v_last_order_item_id
              AND new_rows.order_item_id <= v_new_max_order_item_id
        )

        AND f.order_status NOT IN ('cancelled', 'returned')

        GROUP BY f.order_date_key

        ON CONFLICT (date_key)

        DO UPDATE SET

            total_orders = EXCLUDED.total_orders,
            total_order_items = EXCLUDED.total_order_items,
            total_quantity = EXCLUDED.total_quantity,
            gross_sales = EXCLUDED.gross_sales,
            total_discounts = EXCLUDED.total_discounts,
            net_sales = EXCLUDED.net_sales,
            total_cost = EXCLUDED.total_cost,
            gross_profit = EXCLUDED.gross_profit,
            refreshed_at = CURRENT_TIMESTAMP;


        UPDATE audit.etl_watermarks

        SET
            last_order_item_id = v_new_max_order_item_id,
            last_loaded_at = CURRENT_TIMESTAMP

        WHERE process_name = 'fact_daily_sales';

    END IF;

END;

$$;


CALL mart.load_fact_daily_sales_incrementally();


SELECT *
FROM mart.fact_daily_sales
ORDER BY date_key;


SELECT *
FROM audit.etl_watermarks
WHERE process_name = 'fact_daily_sales';