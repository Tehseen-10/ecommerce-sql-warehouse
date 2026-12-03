SELECT
    o.order_id,
    o.order_number,
    o.customer_id,
    o.order_ts,
    o.order_status

FROM core.orders o

WHERE NOT EXISTS (
    SELECT 1
    FROM core.payments p
    WHERE p.order_id = o.order_id
      AND p.payment_status = 'successful'
)

ORDER BY o.order_ts DESC;