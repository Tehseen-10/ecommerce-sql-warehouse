# NovaCart — End-to-End E-commerce Analytics and Data Warehouse

An end-to-end e-commerce analytics and data warehousing project built with Python, PostgreSQL, and SQL. This project demonstrates data generation, ETL pipeline development, dimensional modeling, data quality validation, business analytics, incremental loading, and database performance optimization.

## Project Overview

NovaCart simulates an e-commerce business and implements a complete analytical data warehouse designed to support business reporting and decision-making.

The warehouse consolidates data across customers, products, orders, payments, shipments, and inventory into structured analytical tables and reusable reporting views.

## Architecture

The project follows a layered data warehouse architecture:

1. **Data Generation:** Python scripts generate realistic sample e-commerce datasets as CSV files.
2. **Raw Layer:** Original CSV records are loaded into PostgreSQL raw tables.
3. **Staging Layer:** Raw records are converted into typed staging tables and validated.
4. **Core Layer:** Validated records are loaded into structured relational tables.
5. **Analytics Mart:** Dimensional models and fact tables support analytical queries.
6. **Reporting Layer:** Reusable SQL views expose business metrics.
7. **Data Quality and Auditing:** Validation results, rejected records, and batch execution history are tracked.
8. **Incremental Processing:** A watermark-based procedure processes newly added order-item records into a daily sales fact table.

## Technology Stack

- Python
- PostgreSQL
- SQL
- PL/pgSQL
- Git and GitHub
- PowerShell
- VS Code
- pgAdmin

## Dataset Overview

The automated pipeline generated the following sample dataset:

| Dataset | Records |
|---|---:|
| Categories | 10 |
| Products | 500 |
| Customers | 3,000 |
| Orders | 12,000 |
| Order Items | 35,790 |
| Payments | 15,009 |
| Shipments | 10,526 |
| Inventory | 8,000 |

These records are generated sample data, not actual customer or transaction information.

## Key Features

### Data Engineering
- Automated dataset generation using Python.
- Raw-to-staging-to-core ETL workflow.
- Typed staging transformations.
- Relational integrity and duplicate validation.
- Batch loading and transaction handling.
- Reusable stored procedures.
- Incremental daily fact loading.

### Data Warehouse
- Dimensional modelng.
- Customer, product, and date dimensions.
- Order-item fact table.
- Payment, shipment, and inventory fact tables.
- Daily sales fact table.

### Business Analytics

The project includes 34 business questions across five analytical categories:

- Sales and Revenue Analytics
- Customer Analytics
- Product and Inventory Analytics
- Payments and Fulfillment Analytics
- Data Engineering

### Reusable SQL Views

Six analytical views provide reusable business reporting:

1. Monthly Revenue
2. Customer Lifetime Value
3. Product Performance
4. Payment Performance
5. Shipment Performance
6. Inventory Status

### Data Quality and Auditing
- Duplicate detection.
- Foreign-key integrity checks.
- Missing-value validation.
- Invalid status and amount checks.
- Batch audit history.
- Rejected-record tracking.
- Warehouse data-quality reporting.

### Performance Optimization
- Strategic database indexes.
- PostgreSQL execution-plan analysis.
- `EXPLAIN (ANALYZE, BUFFERS)`.
- Table statistics updates using `ANALYZE`.

## Project Structure

```text
ecommerce-sql-warehouse/
│
├── docs/
│
├── scripts/
│   ├── generate_catalog.py
│   ├── generate_cutomers.py
│   ├── generate_orders.py
│   ├── generate_order_items.py
│   ├── generate_payments.py
│   ├── generate_shipments.py
│   ├── generate_inventory.py
│   ├── validate_catalog.py
│   ├── validate_customers.py
│   ├── validate_order_items.py
│   ├── validate_payments.py
│   ├── validate_shipments.py
│   ├── validate_inventory.py
│   └── run_pipeline.py
│
├── sql/
│   ├── 02_create_core_tables.sql
│   ├── 03_create_raw_tables.sql
│   ├── 04_validate_raw_data.sql
│   ├── 05_create_staging_tables.sql
│   ├── 06_load_staging.sql
│   ├── 07_validate_staging.sql
│   ├── 08_load_core.sql
│   ├── 09_validate_core.sql
│   ├── 10_create_mart_tables.sql
│   ├── 11_populate_mart_tables.sql
│   ├── 12_business_analytics.sql
│   ├── 13_performance_indexes.sql
│   ├── views/
│   └── business_questions/
│
├── tests/
│   └── 14_warehouse_data_quality_checks.sql
│
├── .gitignore
├── requirements.txt
└── README.md
```

## Running the Project

### Prerequisites

- Python installed.
- PostgreSQL installed.
- PostgreSQL command-line client (`psql`) available in PATH.
- Git installed.

### 1. Clone the Repository

```bash
git clone https://github.com/Tehseen-10/ecommerce-sql-warehouse.git
cd ecommerce-sql-warehouse
```

### 2. Create and Activate a Virtual Environment

On Windows PowerShell:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

### 3. Install Dependencies

```powershell
pip install -r requirements.txt
```

### 4. Create an Empty PostgreSQL Database

Create a new empty database in PostgreSQL for the pipeline build.

Do not select an existing populated database.

### 5. Run the Automated Pipeline

```powershell
python scripts/run_pipeline.py
```

Enter the PostgreSQL connection details when prompted.

Verify the target database name before authorizing the build. The runner requires the confirmation `BUILD` before proceeding.

The pipeline generates sample datasets, loads the warehouse layers, builds reporting objects, and executes data-quality checks.

## Pipeline Execution Results

The end-to-end pipeline was successfully executed against a separate test database:

`novacart_pipeline_test`

The execution completed with:

- Successful raw, staging, and core loading.
- Successful analytics mart population.
- Six reporting views created.
- Six performance indexes installed.
- Daily incremental fact procedure executed.
- Fifteen warehouse data-quality checks passed with zero failed records.

## Author

**Tehseen**

Data Engineering Portfolio Project

GitHub: [Tehseen-10](https://github.com/Tehseen-10)

---

*NovaCart is an educational and portfolio-focused data engineering project demonstrating an end-to-end analytical warehouse workflow.*