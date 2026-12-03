
import csv
import random
from pathlib import Path
from decimal import Decimal
from datetime import datetime, timedelta
from collections import Counter


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
ORDER_ITEMS_FILE = RAW_DIR / "order_items.csv"
OUTPUT_FILE = RAW_DIR / "payments.csv"


RANDOM_SEED = 42
rng = random.Random(RANDOM_SEED)

PAYMENT_METHODS = [
    "credit_card",
    "debit_card",
    "paypal",
    "bank_transfer",
    "cash_on_delivery"
]

PAYMENT_STATUSES = [
    "successful",
    "failed",
    "pending",
    "refunded",
    "initiated"
]

PAYMENT_STATUS_WEIGHTS = [
    0.82,
    0.08,
    0.06,
    0.03,
    0.01
]

RETRY_PROBABILITY = 0.25


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        return list(csv.DictReader(file))


if not ORDERS_FILE.exists():
    raise FileNotFoundError("orders.csv was not found.")

if not ORDER_ITEMS_FILE.exists():
    raise FileNotFoundError("order_items.csv was not found.")


orders = read_csv(ORDERS_FILE)
order_items = read_csv(ORDER_ITEMS_FILE)

print("Orders loaded:", len(orders))
print("Order items loaded:", len(order_items))

if not orders or not order_items:
    raise ValueError("Orders or order items dataset is empty.")


order_totals = {}

for item in order_items:

    order_id = item["order_id"]

    quantity = int(item["quantity"])
    unit_price = Decimal(item["unit_price"])
    discount_amount = Decimal(item["discount_amount"])

    if quantity <= 0 or unit_price < 0 or discount_amount < 0:
        raise ValueError(f"Invalid order-item values for order {order_id}.")

    line_total = (quantity * unit_price) - discount_amount

    if line_total < 0:
        raise ValueError(f"Discount exceeds gross amount for order {order_id}.")

    order_totals[order_id] = (
        order_totals.get(order_id, Decimal("0.00")) + line_total
    )


order_ids = {order["order_id"] for order in orders}

if len(order_ids) != len(orders):
    raise ValueError("Duplicate order IDs found in orders.csv.")

missing_totals = order_ids - set(order_totals)

if missing_totals:
    raise ValueError(
        f"Orders without order-item totals: {len(missing_totals)}"
    )

print("Orders with calculated totals:", len(order_totals))


payments = []
payment_id = 1

for order in orders:

    order_id = order["order_id"]
    order_total = order_totals[order_id].quantize(Decimal("0.01"))

    order_datetime = datetime.fromisoformat(order["order_ts"])

    retry_payment = rng.random() < RETRY_PROBABILITY

    final_status = rng.choices(
        PAYMENT_STATUSES,
        weights=PAYMENT_STATUS_WEIGHTS,
        k=1
    )[0]

    if retry_payment:
        attempt_statuses = ["failed", final_status]
    else:
        attempt_statuses = [final_status]

    elapsed_minutes = 0

    for status in attempt_statuses:

        elapsed_minutes += rng.randint(5, 180)

        payment_datetime = order_datetime + timedelta(
            minutes=elapsed_minutes
        )

        payment_method = rng.choice(PAYMENT_METHODS)

        payment_ts = (
            ""
            if status == "initiated"
            else payment_datetime.isoformat()
        )

        transaction_reference = (
            ""
            if status == "initiated"
            else f"NC-TXN-{payment_id:08d}"
        )

        payment = {
            "payment_id": payment_id,
            "order_id": order_id,
            "payment_ts": payment_ts,
            "payment_method": payment_method,
            "payment_status": status,
            "amount": f"{order_total:.2f}",
            "transaction_reference": transaction_reference
        }

        payments.append(payment)

        payment_id += 1


fieldnames = [
    "payment_id",
    "order_id",
    "payment_ts",
    "payment_method",
    "payment_status",
    "amount",
    "transaction_reference"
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
    writer.writerows(payments)


saved_payments = read_csv(OUTPUT_FILE)

if len(saved_payments) != len(payments):
    raise ValueError("Payment CSV record count does not match.")

saved_payment_ids = [
    payment["payment_id"] for payment in saved_payments
]

if len(saved_payment_ids) != len(set(saved_payment_ids)):
    raise ValueError("Duplicate payment IDs detected.")

transaction_references = [
    payment["transaction_reference"]
    for payment in saved_payments
    if payment["transaction_reference"]
]

if len(transaction_references) != len(set(transaction_references)):
    raise ValueError("Duplicate transaction references detected.")


status_counts = Counter(
    payment["payment_status"] for payment in saved_payments
)

print("\n========== PAYMENT GENERATION RESULTS ==========")

print("Orders processed:", len(orders))
print("Orders with calculated totals:", len(order_totals))
print("Total payments generated:", len(payments))

print("\nPayment status breakdown:")

for status, count in sorted(status_counts.items()):
    print(f"{status}: {count}")

print("\nFirst 3 payment records:")

for payment in saved_payments[:3]:
    print(payment)

print("\n========== PAYMENT CSV VERIFICATION ==========")

print("Records generated:", len(payments))
print("Records saved:", len(saved_payments))
print("Unique payment IDs:", len(set(saved_payment_ids)))
print("Unique transaction references:", len(set(transaction_references)))
print("Output file:", OUTPUT_FILE)

print("\nPAYMENT GENERATION AND VERIFICATION SUCCESSFUL!")
