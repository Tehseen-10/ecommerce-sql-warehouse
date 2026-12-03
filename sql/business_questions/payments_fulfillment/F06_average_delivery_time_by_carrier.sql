SELECT
    carrier,
    COUNT(*) AS delivered_shipments,

    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (delivered_at - shipped_at))
            / 86400.0
        ),
        2
    ) AS average_delivery_days

FROM core.shipments

WHERE shipped_at IS NOT NULL
  AND delivered_at IS NOT NULL

GROUP BY carrier

ORDER BY average_delivery_days ASC;