SELECT
    COUNT(*) AS total_orders,

    COUNT(*) FILTER (
        WHERE order_status IN ('cancelled', 'returned')
    ) AS cancelled_returned_orders,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE order_status IN ('cancelled', 'returned')
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS cancelled_returned_percentage

FROM core.orders;