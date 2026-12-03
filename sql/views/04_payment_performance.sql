CREATE OR REPLACE VIEW mart.vw_payment_performance AS

SELECT
    payment_method,

    COUNT(*) AS total_payment_attempts,

    COUNT(*) FILTER (
        WHERE payment_status = 'successful'
    ) AS successful_payments,

    COUNT(*) FILTER (
        WHERE payment_status = 'failed'
    ) AS failed_payments,

    COUNT(*) FILTER (
        WHERE payment_status = 'pending'
    ) AS pending_payments,

    COUNT(*) FILTER (
        WHERE payment_status = 'refunded'
    ) AS refunded_payments,

    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE payment_status = 'failed'
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS failure_rate_percentage,

    ROUND(
        COALESCE(
            SUM(amount) FILTER (
                WHERE payment_status = 'successful'
            ), 0
        ),
        2
    ) AS successfully_collected,

    ROUND(
        COALESCE(
            SUM(amount) FILTER (
                WHERE payment_status = 'refunded'
            ), 0
        ),
        2
    ) AS refunded_amount

FROM core.payments

GROUP BY payment_method;

SELECT *
FROM mart.vw_payment_performance
ORDER BY total_payment_attempts DESC;