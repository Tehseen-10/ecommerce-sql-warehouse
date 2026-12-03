
import csv
import random
from pathlib import Path
from decimal import Decimal
from datetime import datetime, timedelta
from collections import Counter


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
OUTPUT_FILE = RAW_DIR / "shipments.csv"

RANDOM_SEED = 42
rng = random.Random(RANDOM_SEED)

CARRIERS = [
    "DHL",
    "FedEx",
    "UPS",
    "USPS",
    "Aramex"
]

SPLIT_SHIPMENT_PROBABILITY = 0.10

ELIGIBLE_ORDER_STATUSES = {
    "shipped",
    "delivered",
    "returned"
}


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


if not ORDERS_FILE.exists():
    raise FileNotFoundError("orders.csv was not found.")


orders = read_csv(ORDERS_FILE)

if not orders:
    raise ValueError("No orders found in orders.csv.")


order_ids = [order["order_id"] for order in orders]

if len(order_ids) != len(set(order_ids)):
    raise ValueError("Duplicate order IDs found.")


shipments = []
shipment_id = 1
split_order_count = 0

order_status_counts = Counter()
shipment_status_counts = Counter()


for order in orders:

    order_status = order["order_status"]
    order_status_counts[order_status] += 1

    if order_status not in ELIGIBLE_ORDER_STATUSES:
        continue

    order_datetime = datetime.fromisoformat(order["order_ts"])

    shipment_count = 1

    if rng.random() < SPLIT_SHIPMENT_PROBABILITY:
        shipment_count = 2
        split_order_count += 1

    for _ in range(shipment_count):

        carrier = rng.choice(CARRIERS)

        shipped_at = order_datetime + timedelta(
            hours=rng.randint(1, 48)
        )

        estimated_delivery_at = shipped_at + timedelta(
            days=rng.randint(2, 7)
        )

        if order_status in {"delivered", "returned"}:

            shipment_status = "delivered"

            delivered_at = shipped_at + timedelta(
                days=rng.randint(1, 10),
                hours=rng.randint(0, 23)
            )

        else:

            shipment_status = "in_transit"
            delivered_at = None

        shipping_cost = (
            Decimal(rng.randint(500, 3500)) / Decimal("100")
        ).quantize(Decimal("0.01"))

        shipment = {
            "shipment_id": shipment_id,
            "order_id": order["order_id"],
            "carrier": carrier,
            "shipped_at": shipped_at.isoformat(),
            "estimated_delivery_at": estimated_delivery_at.isoformat(),
            "delivered_at": (
                delivered_at.isoformat()
                if delivered_at is not None
                else ""
            ),
            "shipment_status": shipment_status,
            "shipping_cost": f"{shipping_cost:.2f}"
        }

        shipments.append(shipment)

        shipment_status_counts[shipment_status] += 1

        shipment_id += 1


fieldnames = [
    "shipment_id",
    "order_id",
    "carrier",
    "shipped_at",
    "estimated_delivery_at",
    "delivered_at",
    "shipment_status",
    "shipping_cost"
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
    writer.writerows(shipments)


saved_shipments = read_csv(OUTPUT_FILE)

if len(saved_shipments) != len(shipments):
    raise ValueError("Shipment CSV record count does not match.")

saved_ids = [
    shipment["shipment_id"]
    for shipment in saved_shipments
]

if len(saved_ids) != len(set(saved_ids)):
    raise ValueError("Duplicate shipment IDs detected.")

valid_order_ids = set(order_ids)

invalid_references = [
    shipment
    for shipment in saved_shipments
    if shipment["order_id"] not in valid_order_ids
]

if invalid_references:
    raise ValueError("Invalid order references detected.")

print("\n========== SHIPMENT GENERATION RESULTS ==========")

print("Orders processed:", len(orders))

print(
    "Eligible orders:",
    sum(
        count
        for status, count in order_status_counts.items()
        if status in ELIGIBLE_ORDER_STATUSES
    )
)

print("Orders with split shipments:", split_order_count)
print("Total shipments generated:", len(shipments))

print("\nShipment status breakdown:")

for status, count in sorted(shipment_status_counts.items()):
    print(f"{status}: {count}")

print("\nFirst 3 shipment records:")

for shipment in saved_shipments[:3]:
    print(shipment)

print("\n========== SHIPMENT CSV VERIFICATION ==========")

print("Records generated:", len(shipments))
print("Records saved:", len(saved_shipments))
print("Unique shipment IDs:", len(set(saved_ids)))
print("Invalid order references:", len(invalid_references))
print("Output file:", OUTPUT_FILE)

print("\nSHIPMENT GENERATION AND VERIFICATION SUCCESSFUL!")
