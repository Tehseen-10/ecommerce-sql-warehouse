
import csv
import random
from pathlib import Path
from collections import Counter


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

PRODUCTS_FILE = RAW_DIR / "products.csv"
OUTPUT_FILE = RAW_DIR / "inventory.csv"

RANDOM_SEED = 42
rng = random.Random(RANDOM_SEED)

WAREHOUSES = [
    "WH-NORTH",
    "WH-SOUTH",
    "WH-EAST",
    "WH-WEST"
]

SNAPSHOT_DATES = [
    "2026-02-01T00:00:00+00:00",
    "2026-05-01T00:00:00+00:00",
    "2026-08-01T00:00:00+00:00",
    "2026-11-01T00:00:00+00:00"
]


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


if not PRODUCTS_FILE.exists():
    raise FileNotFoundError("products.csv was not found.")


products = read_csv(PRODUCTS_FILE)

if not products:
    raise ValueError("No products found.")

product_ids = [product["product_id"] for product in products]

if len(product_ids) != len(set(product_ids)):
    raise ValueError("Duplicate product IDs found.")

inventory_records = []
inventory_id = 1

for product in products:

    product_id = product["product_id"]

    for warehouse in WAREHOUSES:

        quantity_on_hand = rng.randint(0, 400)
        reorder_level = rng.randint(15, 60)

        for snapshot_index, snapshot_at in enumerate(SNAPSHOT_DATES):

            if snapshot_index > 0:

                stock_change = rng.randint(-70, 90)

                quantity_on_hand = max(
                    0,
                    quantity_on_hand + stock_change
                )

            quantity_reserved = rng.randint(
                0,
                min(quantity_on_hand, 40)
            )

            inventory_record = {
                "inventory_id": inventory_id,
                "product_id": product_id,
                "warehouse_code": warehouse,
                "quantity_on_hand": quantity_on_hand,
                "quantity_reserved": quantity_reserved,
                "reorder_level": reorder_level,
                "snapshot_at": snapshot_at
            }

            inventory_records.append(inventory_record)

            inventory_id += 1


fieldnames = [
    "inventory_id",
    "product_id",
    "warehouse_code",
    "quantity_on_hand",
    "quantity_reserved",
    "reorder_level",
    "snapshot_at"
]


with OUTPUT_FILE.open(
    "w",
    encoding="utf-8",
    newline=""
) as file:

    writer = csv.DictWriter(
        file,
        fieldnames=fieldnames
    )

    writer.writeheader()
    writer.writerows(inventory_records)


saved_inventory = read_csv(OUTPUT_FILE)

if len(saved_inventory) != len(inventory_records):
    raise ValueError("Inventory CSV record count does not match.")

saved_ids = [
    record["inventory_id"]
    for record in saved_inventory
]

if len(saved_ids) != len(set(saved_ids)):
    raise ValueError("Duplicate inventory IDs detected.")

unique_combinations = {
    (
        record["product_id"],
        record["warehouse_code"],
        record["snapshot_at"]
    )
    for record in saved_inventory
}

if len(unique_combinations) != len(saved_inventory):
    raise ValueError("Duplicate product-warehouse-snapshot combinations.")

invalid_quantities = [
    record
    for record in saved_inventory
    if int(record["quantity_on_hand"]) < 0
    or int(record["quantity_reserved"]) < 0
    or int(record["reorder_level"]) < 0
    or int(record["quantity_reserved"]) > int(record["quantity_on_hand"])
]

if invalid_quantities:
    raise ValueError("Invalid inventory quantities detected.")

warehouse_counts = Counter(
    record["warehouse_code"]
    for record in saved_inventory
)

print("\n========== INVENTORY GENERATION RESULTS ==========")

print("Products processed:", len(products))
print("Warehouses:", len(WAREHOUSES))
print("Snapshot dates:", len(SNAPSHOT_DATES))
print("Total inventory records:", len(inventory_records))

print("\nWarehouse breakdown:")

for warehouse, count in sorted(warehouse_counts.items()):
    print(f"{warehouse}: {count}")

print("\nFirst 3 inventory records:")

for record in saved_inventory[:3]:
    print(record)

print("\n========== INVENTORY CSV VERIFICATION ==========")

print("Records generated:", len(inventory_records))
print("Records saved:", len(saved_inventory))
print("Unique inventory IDs:", len(set(saved_ids)))
print("Unique product-warehouse-snapshot combinations:", len(unique_combinations))
print("Invalid inventory records:", len(invalid_quantities))
print("Output file:", OUTPUT_FILE)

print("\nINVENTORY GENERATION AND VERIFICATION SUCCESSFUL!")