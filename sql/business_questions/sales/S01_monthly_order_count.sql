SELECT
    d.calendar_year,
    d.month_number,
    d.month_name,
    COUNT(DISTINCT f.order_id) AS total_orders

FROM mart.fact_order_item f

INNER JOIN mart.dim_date d
    ON f.order_date_key = d.date_key

GROUP BY
    d.calendar_year,
    d.month_number,
    d.month_name

ORDER BY
    d.calendar_year,
    d.month_number;