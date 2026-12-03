CREATE INDEX IF NOT EXISTS idx_fact_order_item_order_date_key
ON mart.fact_order_item (order_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_item_product
ON mart.fact_order_item (product_key);

CREATE INDEX IF NOT EXISTS idx_fact_order_item_customer
ON mart.fact_order_item (customer_key);

CREATE INDEX IF NOT EXISTS idx_payments_order
ON core.payments (order_id);

CREATE INDEX IF NOT EXISTS idx_shipments_order
ON core.shipments (order_id);

CREATE INDEX IF NOT EXISTS idx_inventory_product_warehouse_snapshot
ON core.inventory (
    product_id,
    warehouse_code,
    snapshot_at DESC
);

ANALYZE mart.fact_order_item;
ANALYZE core.payments;
ANALYZE core.shipments;
ANALYZE core.inventory;

SELECT
    schemaname,
    tablename,
    indexname
FROM pg_indexes
WHERE schemaname IN ('mart', 'core')
  AND indexname IN (
      'idx_fact_order_item_order_date_key',
      'idx_fact_order_item_product',
      'idx_fact_order_item_customer',
      'idx_payments_order',
      'idx_shipments_order',
      'idx_inventory_product_warehouse_snapshot'
  )
ORDER BY tablename, indexname;
