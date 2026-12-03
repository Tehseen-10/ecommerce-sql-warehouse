CREATE OR REPLACE VIEW mart.vw_shipment_performance AS

SELECT
    carrier,

    COUNT(*) AS total_shipments,

    COUNT(*) FILTER (
        WHERE shipped_at IS NOT NULL
          AND delivered_at IS NOT NULL
    ) AS completed_shipments,

    COUNT(*) FILTER (
        WHERE delivered_at IS NOT NULL
          AND estimated_delivery_at IS NOT NULL
          AND delivered_at > estimated_delivery_at
    ) AS late_shipments,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE delivered_at IS NOT NULL
              AND estimated_delivery_at IS NOT NULL
              AND delivered_at > estimated_delivery_at
        )
        / NULLIF(
            COUNT(*) FILTER (
                WHERE delivered_at IS NOT NULL
                  AND estimated_delivery_at IS NOT NULL
            ),
            0
        ),
        2
    ) AS late_delivery_rate_percentage,

    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (delivered_at - shipped_at))
            / 86400.0
        ) FILTER (
            WHERE shipped_at IS NOT NULL
              AND delivered_at IS NOT NULL
        ),
        2
    ) AS average_delivery_days

FROM core.shipments

GROUP BY carrier;

SELECT *
FROM mart.vw_shipment_performance
ORDER BY late_delivery_rate_percentage DESC NULLS LAST;