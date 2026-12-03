SELECT
    d.calendar_year,
    d.month_number,
    d.month_name,

    COUNT(DISTINCT f.order_id) AS total_orders,

    SUM(f.gross_amount) AS gross_sales,

    SUM(f.discount_amount) AS total_discounts,

    SUM(f.net_amount) AS net_sales

FROM mart.fact_order_item f

INNER JOIN mart.dim_date d
    ON f.order_date_key = d.date_key

WHERE f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    d.calendar_year,
    d.month_number,
    d.month_name

ORDER BY
    d.calendar_year,
    d.month_number;