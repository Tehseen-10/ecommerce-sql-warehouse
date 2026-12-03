WITH customer_orders AS (
    SELECT
        customer_key,
        order_id,
        MIN(created_at) AS order_date
    FROM mart.fact_order_item
    WHERE order_status NOT IN ('cancelled', 'returned')
    GROUP BY
        customer_key,
        order_id
),

ranked_orders AS (
    SELECT
        customer_key,
        order_id,
        order_date,
        ROW_NUMBER() OVER (
            PARTITION BY customer_key
            ORDER BY order_date, order_id
        ) AS order_rank
    FROM customer_orders
)

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    r.order_id AS first_order_id,
    r.order_date AS first_purchase_date,
    EXTRACT(YEAR FROM r.order_date) AS calendar_year,
    EXTRACT(MONTH FROM r.order_date) AS month_number

FROM ranked_orders r

INNER JOIN mart.dim_customer c
    ON r.customer_key = c.customer_key

WHERE r.order_rank = 1

ORDER BY
    r.order_date,
    c.customer_id;