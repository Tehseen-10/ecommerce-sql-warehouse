from __future__ import annotations

import getpass
import os
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"
SCRIPTS_DIR = PROJECT_ROOT / "scripts"
SQL_DIR = PROJECT_ROOT / "sql"

PYTHON_STEPS = [
    ("Generate categories and products", "generate_catalog.py"),
    ("Validate catalog", "validate_catalog.py"),
    ("Generate customers", "generate_cutomers.py"),
    ("Validate customers", "validate_customers.py"),
    ("Generate orders", "generate_orders.py"),
    ("Generate order items", "generate_order_items.py"),
    ("Validate order items", "validate_order_items.py"),
    ("Generate payments", "generate_payments.py"),
    ("Validate payments", "validate_payments.py"),
    ("Generate shipments", "generate_shipments.py"),
    ("Validate shipments", "validate_shipments.py"),
    ("Generate inventory", "generate_inventory.py"),
    ("Validate inventory", "validate_inventory.py"),
]

RAW_CSV_TABLES = [
    ("categories", ["category_id", "category_name"]),
    (
        "customers",
        [
            "customer_id", "email", "first_name", "last_name", "city",
            "country_code", "created_at", "is_active",
        ],
    ),
    (
        "products",
        [
            "product_id", "sku", "product_name", "category_id", "unit_price",
            "unit_cost", "is_active", "created_at",
        ],
    ),
    (
        "orders",
        [
            "order_id", "order_number", "customer_id", "order_ts", "order_status",
            "currency_code", "shipping_country", "updated_at",
        ],
    ),
    (
        "order_items",
        [
            "order_item_id", "order_id", "product_id", "quantity", "unit_price",
            "discount_amount", "created_at",
        ],
    ),
    (
        "payments",
        [
            "payment_id", "order_id", "payment_ts", "payment_method",
            "payment_status", "amount", "transaction_reference",
        ],
    ),
    (
        "shipments",
        [
            "shipment_id", "order_id", "carrier", "shipped_at",
            "estimated_delivery_at", "delivered_at", "shipment_status",
            "shipping_cost",
        ],
    ),
    (
        "inventory",
        [
            "inventory_id", "product_id", "warehouse_code", "quantity_on_hand",
            "quantity_reserved", "reorder_level", "snapshot_at",
        ],
    ),
]


class PipelineError(RuntimeError):
    pass


def print_banner(message: str) -> None:
    print("\n" + "=" * 76)
    print(message)
    print("=" * 76, flush=True)


def ask_setting(label: str, env_name: str, default: str | None = None) -> str:
    existing = os.environ.get(env_name)
    if existing:
        return existing

    if default is None:
        answer = input(f"{label}: ").strip()
        if not answer:
            raise PipelineError(f"{label} is required.")
        return answer

    answer = input(f"{label} [{default}]: ").strip()
    return answer or default


def find_psql() -> str:
    configured = os.environ.get("PSQL_BIN")
    if configured and Path(configured).is_file():
        return configured

    found = shutil.which("psql")
    if found:
        return found

    candidates = [
        Path(r"C:\Program Files\PostgreSQL\18\bin\psql.exe"),
        Path(r"C:\Program Files\PostgreSQL\17\bin\psql.exe"),
        Path(r"C:\Program Files\PostgreSQL\16\bin\psql.exe"),
    ]
    for candidate in candidates:
        if candidate.is_file():
            return str(candidate)

    raise PipelineError(
        "Could not find psql.exe. Add PostgreSQL's bin folder to PATH or set PSQL_BIN."
    )


def configure_database() -> tuple[str, dict[str, str]]:
    psql = find_psql()

    print("\nPostgreSQL connection settings")
    host = ask_setting("Host", "PGHOST", "localhost")
    port = ask_setting("Port", "PGPORT", "5432")
    database = ask_setting(
        "NEW empty database name (do not use your existing project database)",
        "PGDATABASE",
        "novacart_pipeline_test",
    )
    username = ask_setting("PostgreSQL username", "PGUSER", "postgres")

    env = os.environ.copy()
    env.update(
        {
            "PGHOST": host,
            "PGPORT": port,
            "PGDATABASE": database,
            "PGUSER": username,
        }
    )

    if not env.get("PGPASSWORD"):
        password = getpass.getpass("PostgreSQL password (input hidden; Enter if none): ")
        env["PGPASSWORD"] = password

    return psql, env


def psql_base(psql: str, env: dict[str, str]) -> list[str]:
    return [
        psql,
        "-X",
        "-v",
        "ON_ERROR_STOP=1",
        "-h",
        env["PGHOST"],
        "-p",
        env["PGPORT"],
        "-U",
        env["PGUSER"],
        "-d",
        env["PGDATABASE"],
    ]


def run_process(
    command: list[str],
    *,
    env: dict[str, str],
    description: str,
    capture: bool = False,
) -> subprocess.CompletedProcess[str]:
    print(f"\n>>> {description}", flush=True)
    try:
        result = subprocess.run(
            command,
            cwd=PROJECT_ROOT,
            env=env,
            text=True,
            capture_output=capture,
            check=False,
        )
    except OSError as exc:
        raise PipelineError(f"Could not start {description}: {exc}") from exc

    if capture:
        if result.stdout:
            print(result.stdout, end="" if result.stdout.endswith("\n") else "\n")
        if result.stderr:
            print(result.stderr, end="" if result.stderr.endswith("\n") else "\n", file=sys.stderr)

    if result.returncode != 0:
        raise PipelineError(
            f"{description} failed with exit code {result.returncode}. "
            "The pipeline stopped; later stages were not run."
        )

    return result


def run_python_step(filename: str, description: str, env: dict[str, str]) -> None:
    path = SCRIPTS_DIR / filename
    if not path.is_file():
        raise PipelineError(f"Required Python script is missing: {path}")

    result = run_process(
        [sys.executable, str(path)],
        env=env,
        description=description,
        capture=True,
    )

    if "VALIDATION FAILED" in result.stdout.upper():
        raise PipelineError(
            f"{description} reported a validation failure. The pipeline stopped."
        )


def run_sql_file(
    psql: str,
    env: dict[str, str],
    relative_path: str,
    description: str,
    *,
    validate: bool = False,
) -> None:
    path = PROJECT_ROOT / relative_path
    if not path.is_file():
        raise PipelineError(f"Required SQL file is missing: {path}")
    if path.stat().st_size == 0:
        raise PipelineError(f"SQL file is empty: {path}")

    command = psql_base(psql, env)
    if validate:
        command.extend(["-A", "-t", "-F", "|"])
    command.extend(["-f", str(path)])

    result = run_process(
        command,
        env=env,
        description=description,
        capture=validate,
    )

    if validate:
        statuses = []
        for line in result.stdout.splitlines():
            token = line.strip().split("|")[-1].strip().upper()
            if token in {"PASS", "REVIEW", "FAIL", "PASSED", "FAILED"}:
                statuses.append(token)

        if not statuses:
            raise PipelineError(
                f"Could not read validation results from {relative_path}. "
                "The pipeline stopped rather than assuming the checks passed."
            )

        failures = [status for status in statuses if status in {"REVIEW", "FAIL", "FAILED"}]
        if failures:
            raise PipelineError(
                f"Validation reported {len(failures)} failing/review checks in "
                f"{relative_path}. Review the output above before continuing."
            )


def verify_target_database_is_empty(
    psql: str,
    env: dict[str, str],
) -> None:
    check_sql = r"""
DO $$
DECLARE
    target_table RECORD;
    table_has_rows BOOLEAN;
BEGIN
    FOR target_table IN
        SELECT table_schema, table_name
        FROM information_schema.tables
        WHERE table_schema IN ('raw', 'staging', 'core', 'mart')
          AND table_type = 'BASE TABLE'
    LOOP
        EXECUTE format(
            'SELECT EXISTS (SELECT 1 FROM %I.%I LIMIT 1)',
            target_table.table_schema,
            target_table.table_name
        ) INTO table_has_rows;

        IF table_has_rows THEN
            RAISE EXCEPTION
                'Database is not empty: %.%. Use a new empty database.',
                target_table.table_schema,
                target_table.table_name;
        END IF;
    END LOOP;
END $$;
"""
    run_process(
        psql_base(psql, env) + ["-c", check_sql],
        env=env,
        description="Check that the target database has no existing warehouse data",
        capture=True,
    )


def backup_raw_folder() -> Path | None:
    if not RAW_DIR.exists() or not any(RAW_DIR.iterdir()):
        return None

    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    backup_dir = PROJECT_ROOT / "data" / f"raw_backup_{timestamp}"
    shutil.copytree(RAW_DIR, backup_dir)
    print(f"Existing raw CSV files backed up to: {backup_dir}")
    return backup_dir


def generate_and_validate_data(env: dict[str, str]) -> None:
    print_banner("STAGE 1 — GENERATE AND VALIDATE RAW CSV DATA")
    for description, filename in PYTHON_STEPS:
        run_python_step(filename, description, env)


def copy_raw_csvs(psql: str, env: dict[str, str]) -> None:
    print_banner("STAGE 2 — LOAD CSV FILES INTO THE RAW SCHEMA")

    for table_name, columns in RAW_CSV_TABLES:
        csv_path = RAW_DIR / f"{table_name}.csv"
        if not csv_path.is_file():
            raise PipelineError(f"Required CSV file is missing: {csv_path}")

        safe_path = csv_path.resolve().as_posix().replace("'", "''")
        column_list = ", ".join(columns)
        copy_command = (
            f"\\copy raw.{table_name} ({column_list}) "
            f"FROM '{safe_path}' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')"
        )

        run_process(
            psql_base(psql, env) + ["-c", copy_command],
            env=env,
            description=f"Load {table_name}.csv into raw.{table_name}",
            capture=True,
        )


def main() -> int:
    print_banner("NOVACART — END-TO-END DATA PIPELINE")
    print("This runner is designed for a NEW, EMPTY PostgreSQL database.")
    print("It regenerates data/raw CSV files; an automatic backup is made first.")
    print("It does not drop schemas or tables.")

    psql, env = configure_database()

    run_process(
        psql_base(psql, env) + ["-c", "SELECT current_database(), current_user;"],
        env=env,
        description="Test PostgreSQL connection",
        capture=True,
    )

    verify_target_database_is_empty(psql, env)

    print(
        "\nThe target database passed the empty-database check.\n"
        f"Database: {env['PGDATABASE']}\n"
        "The existing populated project database must not be selected."
    )
    confirmation = input("Type BUILD to generate data and build the warehouse: ").strip()
    if confirmation != "BUILD":
        print("Cancelled. No generators or database load steps were run.")
        return 0

    backup_raw_folder()
    generate_and_validate_data(env)

    print_banner("STAGE 3 — CREATE DATABASE SCHEMAS AND TABLES")
    run_sql_file(psql, env, "sql/02_create_core_tables.sql", "Create core tables")
    run_sql_file(psql, env, "sql/03_create_raw_tables.sql", "Create raw tables")

    copy_raw_csvs(psql, env)
    run_sql_file(
        psql, env, "sql/04_validate_raw_data.sql",
        "Validate raw database records", validate=True
    )

    print_banner("STAGE 4 — LOAD AND VALIDATE STAGING")
    run_sql_file(psql, env, "sql/05_create_staging_tables.sql", "Create staging tables")
    run_sql_file(psql, env, "sql/06_load_staging.sql", "Load typed records into staging")
    run_sql_file(
        psql, env, "sql/07_validate_staging.sql",
        "Validate staging records", validate=True
    )

    print_banner("STAGE 5 — LOAD AND VALIDATE CORE")
    run_sql_file(psql, env, "sql/08_load_core.sql", "Load trusted core tables")
    run_sql_file(
        psql, env, "sql/09_validate_core.sql",
        "Validate core tables", validate=True
    )
    run_sql_file(
        psql, env,
        "sql/business_questions/data_engineering/D08_repeatable_stored_procedure.sql",
        "Create and call the category-load procedure",
    )
    run_sql_file(
        psql, env,
        "sql/business_questions/data_engineering/D09_audit_rejected_records_and_batch_metrics.sql",
        "Record the category batch audit",
    )

    print_banner("STAGE 6 — BUILD THE ANALYTICS MART")
    run_sql_file(psql, env, "sql/10_create_mart_tables.sql", "Create analytics mart tables")
    run_sql_file(psql, env, "sql/11_populate_mart_tables.sql", "Populate analytics mart tables")
    run_sql_file(psql, env, "sql/13_performance_indexes.sql", "Create and analyze performance indexes")

    print_banner("STAGE 7 — CREATE REUSABLE VIEWS")
    view_dir = SQL_DIR / "views"
    view_files = sorted(view_dir.glob("*.sql"))
    if not view_files:
        raise PipelineError(f"No view SQL files found in {view_dir}")
    for view_file in view_files:
        run_sql_file(
            psql,
            env,
            view_file.relative_to(PROJECT_ROOT).as_posix(),
            f"Create view from {view_file.name}",
        )

    print_banner("STAGE 8 — INSTALL DAILY INCREMENTAL FACT LOAD")
    run_sql_file(
        psql, env,
        "sql/business_questions/data_engineering/D10_daily_fact_and_incremental_loading.sql",
        "Create and run the daily incremental fact procedure",
    )

    print_banner("STAGE 9 — RUN WAREHOUSE DATA-QUALITY CHECKS")
    run_sql_file(
        psql, env,
        "tests/14_warehouse_data_quality_checks.sql",
        "Run warehouse data-quality checks",
        validate=True,
    )

    print_banner("PIPELINE COMPLETED SUCCESSFULLY")
    print(f"Database: {env['PGDATABASE']}")
    print("Raw, staging, core, mart, views, indexes, audit, and daily fact load are ready.")
    print("Your original populated database was not selected or modified by this run.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (PipelineError, KeyboardInterrupt) as exc:
        if isinstance(exc, KeyboardInterrupt):
            print("\nPipeline interrupted by user.", file=sys.stderr)
            raise SystemExit(130)
        print(f"\nPIPELINE STOPPED: {exc}", file=sys.stderr)
        raise SystemExit(1)
