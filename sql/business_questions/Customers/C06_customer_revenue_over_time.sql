WITH customer_monthly_revenue AS (
    SELECT
        f.customer_key,
        d.calendar_year,
        d.month_number,
        d.month_name,
        SUM(f.net_amount) AS monthly_revenue

    FROM mart.fact_order_item f

    INNER JOIN mart.dim_date d
        ON f.order_date_key = d.date_key

    WHERE f.order_status NOT IN ('cancelled', 'returned')

    GROUP BY
        f.customer_key,
        d.calendar_year,
        d.month_number,
        d.month_name
)

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    r.calendar_year,
    r.month_number,
    r.month_name,

    ROUND(r.monthly_revenue, 2) AS monthly_revenue,

    ROUND(
        SUM(r.monthly_revenue) OVER (
            PARTITION BY r.customer_key
            ORDER BY r.calendar_year, r.month_number
        ),
        2
    ) AS cumulative_revenue

FROM customer_monthly_revenue r

INNER JOIN mart.dim_customer c
    ON r.customer_key = c.customer_key

ORDER BY
    c.customer_id,
    r.calendar_year,
    r.month_number;