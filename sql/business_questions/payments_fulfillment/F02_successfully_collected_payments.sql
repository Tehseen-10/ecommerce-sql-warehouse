SELECT
    COUNT(*) AS successful_payment_count,
    ROUND(COALESCE(SUM(amount), 0), 2) AS total_successfully_collected

FROM core.payments

WHERE payment_status = 'successful';