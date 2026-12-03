BEGIN;

DO $$
DECLARE
    inserted_rows INTEGER;
BEGIN

    IF EXISTS (
        SELECT 1
        FROM staging.categories
        WHERE category_id IS NULL
           OR NULLIF(BTRIM(category_name), '') IS NULL
    ) THEN
        RAISE EXCEPTION 'Invalid category records detected. Batch rejected.';
    END IF;

    IF EXISTS (
        SELECT category_id
        FROM staging.categories
        GROUP BY category_id
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate category IDs detected. Batch rejected.';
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

    RAISE NOTICE 'Successfully inserted % new categories.', inserted_rows;

END $$;

COMMIT;