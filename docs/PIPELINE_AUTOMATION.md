# NovaCart pipeline automation

## What this patch adds

- `scripts/run_pipeline.py`: orchestrates the Python generators, Python validators, PostgreSQL loads, SQL validators, mart build, indexes, reusable views, audit steps, daily incremental fact load, and final warehouse data-quality checks.
- `sql/02_create_core_tables.sql`: creates the core tables required by `08_load_core.sql`.
- `sql/06_load_staging.sql`: loads and casts the raw text records into typed staging tables. The previous file in the project archive was empty.
- `sql/13_performance_indexes.sql`: includes the order-date index as well as the other indexes.
- `tests/14_warehouse_data_quality_checks.sql`: reusable checks recorded in the audit schema.

## Important: use a new empty database

The runner is intended for a fresh build. It refuses to continue if it finds rows in the `raw`, `staging`, `core`, or `mart` schemas in the selected database. This protects the populated project database from duplicate loads.

In pgAdmin, create a new database named `novacart_pipeline_test` (or choose another empty database). Do not select the database that currently contains the completed NovaCart project.

## Run it

From the project root in the activated virtual environment:

```powershell
python scripts/run_pipeline.py
```

The runner asks for PostgreSQL host, port, database, username, and password. Defaults are `localhost`, `5432`, `novacart_pipeline_test`, and `postgres`. The password is requested with hidden input and is not written into the Python file.

The runner asks you to type `BUILD` before it starts. It backs up an existing `data/raw` folder to a timestamped `data/raw_backup_...` folder before the generators overwrite the CSV files.

## Execution order

1. Generate and validate the deterministic CSV datasets.
2. Create core and raw tables.
3. Copy the eight CSV files into the raw schema.
4. Validate raw records.
5. Create staging tables, load typed staging records, and validate them.
6. Load core tables and validate them.
7. Install the category load procedure and category batch audit.
8. Create and populate the analytical mart.
9. Create indexes and all six reusable views.
10. Install and run the daily incremental fact load.
11. Run the warehouse data-quality checks.

The runner stops at the first command or validation failure. It does not drop schemas or tables. A failed build may leave some completed stages in the new database; inspect the error before deciding how to proceed.
