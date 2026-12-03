
import csv
from pathlib import Path
from datetime import datetime
from decimal import Decimal, InvalidOperation


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
PRODUCTS_FILE = RAW_DIR / "products.csv"
ORDER_ITEMS_FILE = RAW_DIR / "order_items.csv"

MIN_QUANTITY = 1
MAX_QUANTITY = 5


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        columns = reader.fieldnames or []
        rows = list(reader)

    return columns, rows


for file_path in [ORDERS_FILE, PRODUCTS_FILE, ORDER_ITEMS_FILE]:
    if not file_path.exists():
        raise FileNotFoundError(f"File not found: {file_path}")


order_columns, orders = read_csv(ORDERS_FILE)
product_columns, products = read_csv(PRODUCTS_FILE)
item_columns, order_items = read_csv(ORDER_ITEMS_FILE)


required_order_columns = {"order_id"}
required_product_columns = {"product_id"}

required_item_columns = {
    "order_item_id",
    "order_id",
    "product_id",
    "quantity",
    "unit_price",
    "discount_amount",
    "created_at"
}


if not required_order_columns.issubset(order_columns):
    raise ValueError("orders.csv is missing required columns.")

if not required_product_columns.issubset(product_columns):
    raise ValueError("products.csv is missing required columns.")

if not required_item_columns.issubset(item_columns):
    raise ValueError("order_items.csv is missing required columns.")

if not orders or not products or not order_items:
    raise ValueError("One or more CSV files contain no records.")


valid_order_ids = {
    row["order_id"].strip()
    for row in orders
    if row.get("order_id") and row["order_id"].strip()
}

valid_product_ids = {
    row["product_id"].strip()
    for row in products
    if row.get("product_id") and row["product_id"].strip()
}


missing_value_count = 0
invalid_id_count = 0
duplicate_id_count = 0
invalid_order_reference_count = 0
invalid_product_reference_count = 0
duplicate_product_count = 0
invalid_quantity_count = 0
invalid_price_count = 0
invalid_discount_count = 0
excessive_discount_count = 0
invalid_timestamp_count = 0

seen_item_ids = set()
seen_order_products = set()


for item in order_items:

    values = {
        field: (item.get(field) or "").strip()
        for field in required_item_columns
    }

    for field in required_item_columns:
        if not values[field]:
            missing_value_count += 1

    item_id = values["order_item_id"]
    order_id = values["order_id"]
    product_id = values["product_id"]

    if item_id:
        if item_id in seen_item_ids:
            duplicate_id_count += 1
        else:
            seen_item_ids.add(item_id)

        try:
            if int(item_id) <= 0:
                invalid_id_count += 1
        except ValueError:
            invalid_id_count += 1

    if order_id and order_id not in valid_order_ids:
        invalid_order_reference_count += 1

    if product_id and product_id not in valid_product_ids:
        invalid_product_reference_count += 1

    if order_id and product_id:
        order_product_pair = (order_id, product_id)

        if order_product_pair in seen_order_products:
            duplicate_product_count += 1
        else:
            seen_order_products.add(order_product_pair)

    quantity_value = None

    try:
        quantity_value = int(values["quantity"])

        if not MIN_QUANTITY <= quantity_value <= MAX_QUANTITY:
            invalid_quantity_count += 1
            quantity_value = None

    except ValueError:
        invalid_quantity_count += 1

    unit_price_value = None

    try:
        unit_price_value = Decimal(values["unit_price"])

        if not unit_price_value.is_finite() or unit_price_value < 0:
            raise InvalidOperation

    except (InvalidOperation, ValueError):
        invalid_price_count += 1
        unit_price_value = None

    discount_value = None

    try:
        discount_value = Decimal(values["discount_amount"])

        if not discount_value.is_finite() or discount_value < 0:
            raise InvalidOperation

    except (InvalidOperation, ValueError):
        invalid_discount_count += 1
        discount_value = None

    if (
        quantity_value is not None
        and unit_price_value is not None
        and discount_value is not None
    ):
        gross_amount = quantity_value * unit_price_value

        if discount_value > gross_amount:
            excessive_discount_count += 1

    try:
        datetime.fromisoformat(
            values["created_at"].replace("Z", "+00:00")
        )
    except ValueError:
        invalid_timestamp_count += 1


checks = [
    ("Records exist", 0 if order_items else 1),
    ("Missing required values", missing_value_count),
    ("Invalid order-item IDs", invalid_id_count),
    ("Duplicate order-item IDs", duplicate_id_count),
    ("Invalid order references", invalid_order_reference_count),
    ("Invalid product references", invalid_product_reference_count),
    ("Duplicate products within the same order", duplicate_product_count),
    ("Invalid quantities", invalid_quantity_count),
    ("Invalid unit prices", invalid_price_count),
    ("Invalid discounts", invalid_discount_count),
    ("Discounts exceeding gross amounts", excessive_discount_count),
    ("Invalid timestamps", invalid_timestamp_count)
]


print("\n========== ORDER ITEMS DATA VALIDATION ==========")

print("Orders available:", len(orders))
print("Products available:", len(products))
print("Order items checked:", len(order_items))

print("\n========== VALIDATION RESULTS ==========")

failed_checks = 0

for check_name, issue_count in checks:

    if issue_count == 0:
        print(f"PASS: {check_name} | Issues: 0")
    else:
        print(f"FAIL: {check_name} | Issues: {issue_count}")
        failed_checks += 1


print("\n========== FINAL REPORT ==========")

print("Total records checked:", len(order_items))
print("Total validation checks:", len(checks))
print("Failed checks:", failed_checks)

if failed_checks == 0:
    print("ALL DATA QUALITY CHECKS PASSED!")
else:
    raise SystemExit("DATA VALIDATION FAILED. Review the issues above.")
