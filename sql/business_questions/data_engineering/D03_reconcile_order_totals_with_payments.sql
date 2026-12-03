WITH order_totals AS (
    SELECT
        order_id,
        SUM(
            quantity * unit_price - discount_amount
        ) AS order_total
    FROM core.order_items
    GROUP BY order_id
),

payment_totals AS (
    SELECT
        order_id,

        SUM(amount) FILTER (
            WHERE payment_status = 'successful'
        ) AS successful_payments,

        SUM(amount) FILTER (
            WHERE payment_status = 'refunded'
        ) AS refunded_amount

    FROM core.payments
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.order_number,
    o.order_status,

    ROUND(COALESCE(ot.order_total, 0), 2) AS order_total,

    ROUND(COALESCE(pt.successful_payments, 0), 2)
        AS successful_payments,

    ROUND(COALESCE(pt.refunded_amount, 0), 2)
        AS refunded_amount,

    ROUND(
        COALESCE(ot.order_total, 0)
        - COALESCE(pt.successful_payments, 0),
        2
    ) AS payment_difference

FROM core.orders o

LEFT JOIN order_totals ot
    ON o.order_id = ot.order_id

LEFT JOIN payment_totals pt
    ON o.order_id = pt.order_id

ORDER BY ABS(
    COALESCE(ot.order_total, 0)
    - COALESCE(pt.successful_payments, 0)
) DESC;