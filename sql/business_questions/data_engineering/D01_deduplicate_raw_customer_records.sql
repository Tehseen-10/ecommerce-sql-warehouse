WITH ranked_customers AS (
    SELECT
        customer_id,
        email,
        first_name,
        last_name,
        city,
        country_code,
        created_at,
        is_active,

        ROW_NUMBER() OVER (
            PARTITION BY BTRIM(customer_id)
            ORDER BY created_at DESC NULLS LAST
        ) AS row_num

    FROM raw.customers

    WHERE NULLIF(BTRIM(customer_id), '') IS NOT NULL
)

SELECT
    customer_id,
    email,
    first_name,
    last_name,
    city,
    country_code,
    created_at,
    is_active

FROM ranked_customers

WHERE row_num = 1

UNION ALL

SELECT
    customer_id,
    email,
    first_name,
    last_name,
    city,
    country_code,
    created_at,
    is_active

FROM raw.customers

WHERE NULLIF(BTRIM(customer_id), '') IS NULL;