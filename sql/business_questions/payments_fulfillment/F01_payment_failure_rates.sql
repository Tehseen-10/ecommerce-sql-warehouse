SELECT
    payment_method,

    COUNT(*) AS total_attempts,

    COUNT(*) FILTER (
        WHERE payment_status = 'failed'
    ) AS failed_attempts,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE payment_status = 'failed'
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS failure_rate_percentage

FROM core.payments

GROUP BY payment_method

ORDER BY failure_rate_percentage DESC;