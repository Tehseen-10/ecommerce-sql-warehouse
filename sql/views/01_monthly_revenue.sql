CREATE OR REPLACE VIEW mart.vw_monthly_revenue AS

SELECT
    d.calendar_year,
    d.month_number,
    d.month_name,

    COUNT(DISTINCT f.order_id) AS total_orders,

    ROUND(SUM(f.gross_amount), 2) AS gross_sales,

    ROUND(SUM(f.discount_amount), 2) AS total_discounts,

    ROUND(SUM(f.net_amount), 2) AS net_sales

FROM mart.fact_order_item f

INNER JOIN mart.dim_date d
    ON f.order_date_key = d.date_key

WHERE f.order_status NOT IN ('cancelled', 'returned')

GROUP BY
    d.calendar_year,
    d.month_number,
    d.month_name;

SELECT *
FROM mart.vw_monthly_revenue
ORDER BY calendar_year, month_number; 