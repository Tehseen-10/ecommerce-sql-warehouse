
import csv
from pathlib import Path
from datetime import datetime
from collections import Counter


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

PRODUCTS_FILE = RAW_DIR / "products.csv"
INVENTORY_FILE = RAW_DIR / "inventory.csv"

WAREHOUSES = {
    "WH-NORTH",
    "WH-SOUTH",
    "WH-EAST",
    "WH-WEST"
}

SNAPSHOT_DATES = {
    "2026-02-01T00:00:00+00:00",
    "2026-05-01T00:00:00+00:00",
    "2026-08-01T00:00:00+00:00",
    "2026-11-01T00:00:00+00:00"
}


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        columns = reader.fieldnames or []
        rows = list(reader)

    return columns, rows


for file_path in [PRODUCTS_FILE, INVENTORY_FILE]:
    if not file_path.exists():
        raise FileNotFoundError(f"File not found: {file_path}")


product_columns, products = read_csv(PRODUCTS_FILE)
inventory_columns, inventory = read_csv(INVENTORY_FILE)


required_product_columns = {
    "product_id"
}

required_inventory_columns = {
    "inventory_id",
    "product_id",
    "warehouse_code",
    "quantity_on_hand",
    "quantity_reserved",
    "reorder_level",
    "snapshot_at"
}


if not required_product_columns.issubset(product_columns):
    raise ValueError("products.csv is missing required columns.")

if not required_inventory_columns.issubset(inventory_columns):
    raise ValueError("inventory.csv is missing required columns.")

if not products or not inventory:
    raise ValueError("One or more datasets are empty.")


valid_product_ids = {
    product["product_id"].strip()
    for product in products
    if product.get("product_id") and product["product_id"].strip()
}

expected_combinations = {
    (product_id, warehouse, snapshot)
    for product_id in valid_product_ids
    for warehouse in WAREHOUSES
    for snapshot in SNAPSHOT_DATES
}

expected_record_count = len(expected_combinations)


missing_value_count = 0
invalid_id_count = 0
duplicate_id_count = 0
invalid_product_count = 0
invalid_warehouse_count = 0
invalid_numeric_count = 0
negative_quantity_count = 0
reserved_exceeds_stock_count = 0
invalid_timestamp_count = 0
unexpected_snapshot_count = 0
duplicate_combination_count = 0
unexpected_combination_count = 0

seen_inventory_ids = set()
seen_combinations = set()
valid_combinations = set()

warehouse_counts = Counter()
snapshot_counts = Counter()


for record in inventory:

    values = {
        field: (record.get(field) or "").strip()
        for field in required_inventory_columns
    }

    missing_value_count += sum(
        1 for value in values.values() if not value
    )

    inventory_id = values["inventory_id"]
    product_id = values["product_id"]
    warehouse = values["warehouse_code"]
    snapshot_at = values["snapshot_at"]

    if inventory_id:
        try:
            if int(inventory_id) <= 0:
                invalid_id_count += 1
        except ValueError:
            invalid_id_count += 1

        if inventory_id in seen_inventory_ids:
            duplicate_id_count += 1
        else:
            seen_inventory_ids.add(inventory_id)

    if product_id not in valid_product_ids:
        invalid_product_count += 1

    if warehouse not in WAREHOUSES:
        invalid_warehouse_count += 1
    else:
        warehouse_counts[warehouse] += 1

    numeric_values = {}

    for field in [
        "quantity_on_hand",
        "quantity_reserved",
        "reorder_level"
    ]:
        try:
            numeric_values[field] = int(values[field])
        except ValueError:
            invalid_numeric_count += 1

    if len(numeric_values) == 3:

        on_hand = numeric_values["quantity_on_hand"]
        reserved = numeric_values["quantity_reserved"]
        reorder = numeric_values["reorder_level"]

        if on_hand < 0 or reserved < 0 or reorder < 0:
            negative_quantity_count += 1

        if reserved > on_hand:
            reserved_exceeds_stock_count += 1

    try:
        snapshot_datetime = datetime.fromisoformat(
            snapshot_at.replace("Z", "+00:00")
        )

        if snapshot_datetime.tzinfo is None:
            raise ValueError("Timezone information is missing.")

    except ValueError:
        invalid_timestamp_count += 1

    if snapshot_at not in SNAPSHOT_DATES:
        unexpected_snapshot_count += 1

    if (
        product_id
        and warehouse
        and snapshot_at
    ):
        combination = (
            product_id,
            warehouse,
            snapshot_at
        )

        if combination in seen_combinations:
            duplicate_combination_count += 1
        else:
            seen_combinations.add(combination)

        if combination in expected_combinations:
            valid_combinations.add(combination)
            snapshot_counts[snapshot_at] += 1
        else:
            unexpected_combination_count += 1


missing_combinations = (
    expected_combinations - valid_combinations
)


record_count_difference = abs(
    len(inventory) - expected_record_count
)


checks = [
    ("Inventory records exist", 0 if inventory else 1),
    ("Missing required values", missing_value_count),
    ("Invalid inventory IDs", invalid_id_count),
    ("Duplicate inventory IDs", duplicate_id_count),
    ("Invalid product references", invalid_product_count),
    ("Invalid warehouse codes", invalid_warehouse_count),
    ("Invalid numeric values", invalid_numeric_count),
    ("Negative inventory quantities", negative_quantity_count),
    ("Reserved quantity exceeds stock", reserved_exceeds_stock_count),
    ("Invalid snapshot timestamps", invalid_timestamp_count),
    ("Unexpected snapshot dates", unexpected_snapshot_count),
    ("Duplicate product-warehouse-snapshot combinations", duplicate_combination_count),
    ("Unexpected product-warehouse-snapshot combinations", unexpected_combination_count),
    ("Missing expected combinations", len(missing_combinations)),
    ("Record count differs from expected layout", record_count_difference)
]


print("\n========== INVENTORY DATA VALIDATION ==========")

print("Products available:", len(products))
print("Warehouses expected:", len(WAREHOUSES))
print("Snapshot dates expected:", len(SNAPSHOT_DATES))
print("Expected inventory records:", expected_record_count)
print("Inventory records checked:", len(inventory))

print("\n========== WAREHOUSE BREAKDOWN ==========")

for warehouse, count in sorted(warehouse_counts.items()):
    print(f"{warehouse}: {count}")

print("\n========== SNAPSHOT BREAKDOWN ==========")

for snapshot, count in sorted(snapshot_counts.items()):
    print(f"{snapshot}: {count}")

print("\n========== VALIDATION RESULTS ==========")

failed_checks = 0

for check_name, issue_count in checks:

    if issue_count == 0:
        print(f"PASS: {check_name} | Issues: 0")
    else:
        print(f"FAIL: {check_name} | Issues: {issue_count}")
        failed_checks += 1


print("\n========== FINAL REPORT ==========")

print("Total inventory records checked:", len(inventory))
print("Unique inventory IDs:", len(seen_inventory_ids))
print("Unique valid combinations:", len(valid_combinations))
print("Total validation checks:", len(checks))
print("Failed checks:", failed_checks)

if failed_checks == 0:
    print("ALL INVENTORY DATA QUALITY CHECKS PASSED!")
else:
    raise SystemExit("INVENTORY DATA VALIDATION FAILED.")
