SELECT
    shipment_id,
    order_id,
    carrier,
    shipped_at,
    estimated_delivery_at,
    delivered_at,
    delivered_at - estimated_delivery_at AS delay_duration

FROM core.shipments

WHERE delivered_at IS NOT NULL
  AND estimated_delivery_at IS NOT NULL
  AND delivered_at > estimated_delivery_at

ORDER BY delay_duration DESC;