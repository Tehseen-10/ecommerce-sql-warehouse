CREATE OR REPLACE PROCEDURE staging.load_categories_to_core()
LANGUAGE plpgsql
AS $$
DECLARE
    inserted_rows INTEGER;
BEGIN

    IF EXISTS (
        SELECT 1
        FROM staging.categories
        WHERE category_id IS NULL
           OR NULLIF(BTRIM(category_name), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'Invalid category records detected.';
    END IF;

    IF EXISTS (
        SELECT category_id
        FROM staging.categories
        GROUP BY category_id
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate category IDs detected.';
    END IF;

    INSERT INTO core.categories (
        category_id,
        category_name
    )
    SELECT
        category_id,
        category_name
    FROM staging.categories
    ON CONFLICT DO NOTHING;

    GET DIAGNOSTICS inserted_rows = ROW_COUNT;

    RAISE NOTICE 'Inserted % categories.', inserted_rows;

END;
$$;

CALL staging.load_categories_to_core();