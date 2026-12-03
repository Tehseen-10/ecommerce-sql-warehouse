WITH monthly_revenue AS (
    SELECT
        d.calendar_year,
        d.month_number,
        d.month_name,
        SUM(f.net_amount) AS net_revenue
    FROM mart.fact_order_item f
    INNER JOIN mart.dim_date d
        ON f.order_date_key = d.date_key
    WHERE f.order_status NOT IN ('cancelled', 'returned')
    GROUP BY
        d.calendar_year,
        d.month_number,
        d.month_name
),

revenue_comparison AS (
    SELECT
        calendar_year,
        month_number,
        month_name,
        net_revenue,
        LAG(net_revenue) OVER (
            ORDER BY calendar_year, month_number
        ) AS previous_month_revenue
    FROM monthly_revenue
)

SELECT
    calendar_year,
    month_number,
    month_name,
    ROUND(net_revenue, 2) AS current_month_revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,
    ROUND(
        (
            (net_revenue - previous_month_revenue)
            / NULLIF(previous_month_revenue, 0)
        ) * 100,
        2
    ) AS growth_percentage
FROM revenue_comparison
ORDER BY calendar_year, month_number;