DROP TABLE IF EXISTS tmp_high_value_customers;

CREATE TEMP TABLE tmp_high_value_customers AS

WITH customer_spending AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        COUNT(DISTINCT f.order_id) AS total_orders,
        SUM(f.net_amount) AS lifetime_spending

    FROM mart.dim_customer c

    INNER JOIN mart.fact_order_item f
        ON c.customer_key = f.customer_key

    WHERE f.order_status NOT IN ('cancelled', 'returned')

    GROUP BY
        c.customer_id,
        c.first_name,
        c.last_name
),

spending_benchmark AS (
    SELECT AVG(lifetime_spending) AS average_spending
    FROM customer_spending
)

SELECT
    cs.customer_id,
    cs.first_name,
    cs.last_name,
    cs.total_orders,
    ROUND(cs.lifetime_spending, 2) AS lifetime_spending

FROM customer_spending cs

CROSS JOIN spending_benchmark sb

WHERE cs.lifetime_spending > sb.average_spending;