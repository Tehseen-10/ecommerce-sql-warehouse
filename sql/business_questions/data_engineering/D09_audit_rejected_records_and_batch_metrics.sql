CREATE SCHEMA IF NOT EXISTS audit;


CREATE TABLE IF NOT EXISTS audit.data_quality_batches (
    batch_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source_table TEXT NOT NULL,
    batch_timestamp TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    total_records BIGINT NOT NULL,
    valid_records BIGINT NOT NULL,
    rejected_records BIGINT NOT NULL,
    duplicate_records BIGINT NOT NULL,
    batch_status TEXT NOT NULL
);


CREATE TABLE IF NOT EXISTS audit.rejected_records (
    rejected_record_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    batch_id BIGINT REFERENCES audit.data_quality_batches(batch_id),
    source_table TEXT NOT NULL,
    record_data JSONB NOT NULL,
    reject_reason TEXT NOT NULL,
    detected_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);


DO $$
DECLARE
    v_batch_id BIGINT;
    v_total BIGINT;
    v_rejected BIGINT;
    v_duplicates BIGINT;

BEGIN

    WITH classified AS (
        SELECT
            category_id,
            category_name,

            CASE
                WHEN category_id IS NULL
                  OR NULLIF(BTRIM(category_name), '') IS NULL
                    THEN 'missing_required_field'

                WHEN COUNT(*) OVER (
                    PARTITION BY category_id
                ) > 1
                    THEN 'duplicate_category_id'
            END AS reject_reason

        FROM staging.categories
    )

    SELECT
        COUNT(*),
        COUNT(*) FILTER (
            WHERE reject_reason IS NOT NULL
        ),
        COUNT(*) FILTER (
            WHERE reject_reason = 'duplicate_category_id'
        )

    INTO
        v_total,
        v_rejected,
        v_duplicates

    FROM classified;


    INSERT INTO audit.data_quality_batches (
        source_table,
        total_records,
        valid_records,
        rejected_records,
        duplicate_records,
        batch_status
    )

    VALUES (
        'staging.categories',
        v_total,
        v_total - v_rejected,
        v_rejected,
        v_duplicates,

        CASE
            WHEN v_rejected = 0 THEN 'passed'
            ELSE 'completed_with_rejections'
        END
    )

    RETURNING batch_id INTO v_batch_id;


    WITH classified AS (
        SELECT
            category_id,
            category_name,

            CASE
                WHEN category_id IS NULL
                  OR NULLIF(BTRIM(category_name), '') IS NULL
                    THEN 'missing_required_field'

                WHEN COUNT(*) OVER (
                    PARTITION BY category_id
                ) > 1
                    THEN 'duplicate_category_id'
            END AS reject_reason

        FROM staging.categories
    )

    INSERT INTO audit.rejected_records (
        batch_id,
        source_table,
        record_data,
        reject_reason
    )

    SELECT
        v_batch_id,
        'staging.categories',

        jsonb_build_object(
            'category_id', category_id,
            'category_name', category_name
        ),

        reject_reason

    FROM classified

    WHERE reject_reason IS NOT NULL;


    RAISE NOTICE
        'Batch ID: %, Total: %, Valid: %, Rejected: %',
        v_batch_id,
        v_total,
        v_total - v_rejected,
        v_rejected;

END $$;


SELECT *
FROM audit.data_quality_batches
ORDER BY batch_id DESC;


SELECT *
FROM audit.rejected_records
ORDER BY rejected_record_id DESC;