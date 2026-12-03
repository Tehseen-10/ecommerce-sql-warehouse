
import csv
import random
from pathlib import Path
from decimal import Decimal


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
PRODUCTS_FILE = RAW_DIR / "products.csv"
OUTPUT_FILE = RAW_DIR / "order_items.csv"


RANDOM_SEED = 42
rng = random.Random(RANDOM_SEED)

MIN_ITEMS = 1
MAX_ITEMS = 5

MIN_QUANTITY = 1
MAX_QUANTITY = 5

DISCOUNT_RATES = [
    Decimal("0.00"),
    Decimal("0.05"),
    Decimal("0.10"),
    Decimal("0.15")
]


with ORDERS_FILE.open("r", encoding="utf-8", newline="") as file:
    orders = list(csv.DictReader(file))

with PRODUCTS_FILE.open("r", encoding="utf-8", newline="") as file:
    products = list(csv.DictReader(file))

print("Orders loaded:", len(orders))
print("Products loaded:", len(products))

if not orders:
    raise ValueError("No orders found in orders.csv")

if not products:
    raise ValueError("No products found in products.csv")

if len(products) < MAX_ITEMS:
    raise ValueError("Not enough products to generate order items.")


order_items = []
order_item_id = 1

for order in orders:

    item_count = rng.randint(MIN_ITEMS, MAX_ITEMS)

    selected_products = rng.sample(products, item_count)

    for product in selected_products:

        quantity = rng.randint(MIN_QUANTITY, MAX_QUANTITY)

        unit_price = Decimal(product["unit_price"])

        line_gross_amount = quantity * unit_price

        discount_rate = rng.choice(DISCOUNT_RATES)

        discount_amount = (
            line_gross_amount * discount_rate
        ).quantize(Decimal("0.01"))

        created_at = order["order_ts"]

        order_item = {
            "order_item_id": order_item_id,
            "order_id": order["order_id"],
            "product_id": product["product_id"],
            "quantity": quantity,
            "unit_price": f"{unit_price:.2f}",
            "discount_amount": f"{discount_amount:.2f}",
            "created_at": created_at
        }

        order_items.append(order_item)

        order_item_id += 1


print("\n---------- GENERATION RESULTS ----------")

print("Orders processed:", len(orders))
print("Total order items generated:", len(order_items))

print("\nFirst 3 order-item records:")

for item in order_items[:3]:
    print(item)


fieldnames = [
    "order_item_id",
    "order_id",
    "product_id",
    "quantity",
    "unit_price",
    "discount_amount",
    "created_at"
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
    writer.writerows(order_items)


with OUTPUT_FILE.open(
    "r",
    encoding="utf-8",
    newline=""
) as file:

    saved_items = list(csv.DictReader(file))

if len(saved_items) != len(order_items):
    raise ValueError("CSV record count does not match generated records.")

saved_ids = [
    item["order_item_id"] for item in saved_items
]

if len(saved_ids) != len(set(saved_ids)):
    raise ValueError("Duplicate order-item IDs detected.")

print("\n---------- CSV VERIFICATION ----------")

print("Records generated:", len(order_items))
print("Records saved:", len(saved_items))
print("Unique order-item IDs:", len(set(saved_ids)))
print("Output file:", OUTPUT_FILE)
print("CSV generation and verification successful!")
