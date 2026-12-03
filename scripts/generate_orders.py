from datetime import datetime, timezone, timedelta
import random
import csv
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]

RAW_DIR = PROJECT_ROOT / "data" / "raw"

with (RAW_DIR / "customers.csv").open(
    "r", encoding="utf-8"
) as file:

    customers = list(csv.DictReader(file))

print("CUSTOMER DATA LOADED")
print("--------------------")
print("Total customers:", len(customers))


ORDER_COUNT = 12000

RANDOM_SEED = 42

rng = random.Random(RANDOM_SEED)


ORDER_STATUSES = [
    "pending",
    "confirmed",
    "shipped",
    "delivered",
    "cancelled",
    "returned"
]

STATUS_WEIGHTS = [8, 5, 12, 65, 7, 3]

selected_customer = rng.choice(customers)

selected_status = rng.choices(
    ORDER_STATUSES,
    weights=STATUS_WEIGHTS,
    k=1
)[0]

print("\nSAMPLE ORDER")
print("------------")

print("Customer ID:", selected_customer["customer_id"])
print("Order status:", selected_status)

def generate_order(order_id):

    customer = rng.choice(customers)

    status = rng.choices(
        ORDER_STATUSES,
        weights=STATUS_WEIGHTS,
        k=1
    )[0]

    customer_created_at = datetime.fromisoformat(
        customer["created_at"]
    )

    latest_date = datetime(
        2026, 10, 31, 23, 59, 59,
        tzinfo=timezone.utc
    )

    available_seconds = int(
        (latest_date - customer_created_at).total_seconds()
    )

    order_ts = customer_created_at + timedelta(
        seconds=rng.randint(0, available_seconds)
    )

    return {
        "order_id": order_id,
        "order_number": f"NC-ORD-{order_id:06d}",
        "customer_id": customer["customer_id"],
        "order_ts": order_ts.isoformat(),
        "order_status": status,
        "currency_code": "USD",
        "shipping_country": customer["country_code"],
        "updated_at": order_ts.isoformat()
    }

ORDER_COLUMNS = [
    "order_id",
    "order_number",
    "customer_id",
    "order_ts",
    "order_status",
    "currency_code",
    "shipping_country",
    "updated_at"
]


OUTPUT_FILE = RAW_DIR / "orders.csv"

with OUTPUT_FILE.open(
    "w",
    newline="",
    encoding="utf-8"
) as file:

    writer = csv.DictWriter(
        file,
        fieldnames=ORDER_COLUMNS
    )

    writer.writeheader()

    for order_id in range(1, ORDER_COUNT + 1):

        order = generate_order(order_id)

        writer.writerow(order)


print("\nORDER GENERATION COMPLETE")
print("-------------------------")
print("Orders generated:", ORDER_COUNT)
print("Output file:", OUTPUT_FILE)