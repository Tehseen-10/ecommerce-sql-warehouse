
import csv
from pathlib import Path
from collections import Counter
from decimal import Decimal, InvalidOperation
from datetime import datetime


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
ORDER_ITEMS_FILE = RAW_DIR / "order_items.csv"
PAYMENTS_FILE = RAW_DIR / "payments.csv"

VALID_STATUSES = {
    "successful",
    "failed",
    "pending",
    "refunded",
    "initiated"
}

VALID_METHODS = {
    "credit_card",
    "debit_card",
    "paypal",
    "bank_transfer",
    "cash_on_delivery"
}


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        columns = reader.fieldnames or []
        rows = list(reader)

    return columns, rows


for file_path in [ORDERS_FILE, ORDER_ITEMS_FILE, PAYMENTS_FILE]:
    if not file_path.exists():
        raise FileNotFoundError(f"File not found: {file_path}")


order_columns, orders = read_csv(ORDERS_FILE)
item_columns, order_items = read_csv(ORDER_ITEMS_FILE)
payment_columns, payments = read_csv(PAYMENTS_FILE)


required_order_columns = {"order_id"}

required_item_columns = {
    "order_id",
    "quantity",
    "unit_price",
    "discount_amount"
}

required_payment_columns = {
    "payment_id",
    "order_id",
    "payment_ts",
    "payment_method",
    "payment_status",
    "amount",
    "transaction_reference"
}


if not required_order_columns.issubset(order_columns):
    raise ValueError("orders.csv is missing required columns.")

if not required_item_columns.issubset(item_columns):
    raise ValueError("order_items.csv is missing required columns.")

if not required_payment_columns.issubset(payment_columns):
    raise ValueError("payments.csv is missing required columns.")

if not orders or not order_items or not payments:
    raise ValueError("One or more datasets are empty.")


order_map = {
    row["order_id"]: row
    for row in orders
    if row["order_id"]
}

order_ids = set(order_map)

order_totals = {}

for item in order_items:

    order_id = item["order_id"]

    quantity = int(item["quantity"])
    unit_price = Decimal(item["unit_price"])
    discount = Decimal(item["discount_amount"])

    line_total = quantity * unit_price - discount

    order_totals[order_id] = (
        order_totals.get(order_id, Decimal("0.00")) + line_total
    )


missing_item_orders = order_ids - set(order_totals)

missing_required_count = 0
invalid_id_count = 0
duplicate_id_count = 0
invalid_order_reference_count = 0
invalid_status_count = 0
invalid_method_count = 0
invalid_amount_count = 0
amount_mismatch_count = 0
invalid_timestamp_count = 0
missing_transaction_timestamp_count = 0
missing_transaction_reference_count = 0
invalid_initiated_details_count = 0
duplicate_reference_count = 0
invalid_timestamp_order_count = 0
missing_order_payments = 0

seen_payment_ids = set()
seen_references = set()
payment_order_ids = set()
status_counts = Counter()
method_counts = Counter()


for payment in payments:

    payment_id = (payment.get("payment_id") or "").strip()
    order_id = (payment.get("order_id") or "").strip()
    payment_ts = (payment.get("payment_ts") or "").strip()
    payment_method = (payment.get("payment_method") or "").strip()
    payment_status = (payment.get("payment_status") or "").strip()
    amount = (payment.get("amount") or "").strip()
    reference = (payment.get("transaction_reference") or "").strip()

    required_values = [
        payment_id,
        order_id,
        payment_method,
        payment_status,
        amount
    ]

    missing_required_count += sum(
        1 for value in required_values if not value
    )

    if payment_id:
        try:
            if int(payment_id) <= 0:
                invalid_id_count += 1
        except ValueError:
            invalid_id_count += 1

        if payment_id in seen_payment_ids:
            duplicate_id_count += 1
        else:
            seen_payment_ids.add(payment_id)

    if order_id not in order_ids:
        invalid_order_reference_count += 1
    else:
        payment_order_ids.add(order_id)

    status_counts[payment_status] += 1
    method_counts[payment_method] += 1

    if payment_status not in VALID_STATUSES:
        invalid_status_count += 1

    if payment_method not in VALID_METHODS:
        invalid_method_count += 1

    amount_value = None

    try:
        amount_value = Decimal(amount)

        if not amount_value.is_finite() or amount_value < 0:
            raise InvalidOperation

    except (InvalidOperation, ValueError):
        invalid_amount_count += 1

    if amount_value is not None and order_id in order_totals:
        expected_amount = order_totals[order_id].quantize(
            Decimal("0.01")
        )

        if amount_value != expected_amount:
            amount_mismatch_count += 1

    if payment_status == "initiated":

        if payment_ts or reference:
            invalid_initiated_details_count += 1

    elif payment_status in VALID_STATUSES:

        if not payment_ts:
            missing_transaction_timestamp_count += 1
        else:
            try:
                payment_datetime = datetime.fromisoformat(
                    payment_ts.replace("Z", "+00:00")
                )

                if order_id in order_map:
                    order_datetime = datetime.fromisoformat(
                        order_map[order_id]["order_ts"].replace(
                            "Z", "+00:00"
                        )
                    )

                    if payment_datetime < order_datetime:
                        invalid_timestamp_order_count += 1

            except (ValueError, TypeError):
                invalid_timestamp_count += 1

        if not reference:
            missing_transaction_reference_count += 1
        else:
            if reference in seen_references:
                duplicate_reference_count += 1
            else:
                seen_references.add(reference)


missing_order_payments = len(order_ids - payment_order_ids)


checks = [
    ("Payment records exist", 0 if payments else 1),
    ("Missing required values", missing_required_count),
    ("Invalid payment IDs", invalid_id_count),
    ("Duplicate payment IDs", duplicate_id_count),
    ("Invalid order references", invalid_order_reference_count),
    ("Orders without order-item totals", len(missing_item_orders)),
    ("Orders without payment attempts", missing_order_payments),
    ("Invalid payment statuses", invalid_status_count),
    ("Invalid payment methods", invalid_method_count),
    ("Invalid payment amounts", invalid_amount_count),
    ("Payment amount mismatches", amount_mismatch_count),
    ("Invalid payment timestamps", invalid_timestamp_count),
    ("Missing payment timestamps", missing_transaction_timestamp_count),
    ("Missing transaction references", missing_transaction_reference_count),
    ("Invalid initiated payment details", invalid_initiated_details_count),
    ("Duplicate transaction references", duplicate_reference_count),
    ("Payments before order timestamps", invalid_timestamp_order_count)
]


print("\n========== PAYMENT DATA VALIDATION ==========")

print("Orders available:", len(orders))
print("Order items available:", len(order_items))
print("Payments checked:", len(payments))

print("\n========== PAYMENT STATUS BREAKDOWN ==========")

for status, count in sorted(status_counts.items()):
    print(f"{status}: {count}")

print("\n========== VALIDATION RESULTS ==========")

failed_checks = 0

for check_name, issue_count in checks:

    if issue_count == 0:
        print(f"PASS: {check_name} | Issues: 0")
    else:
        print(f"FAIL: {check_name} | Issues: {issue_count}")
        failed_checks += 1


print("\n========== FINAL REPORT ==========")

print("Total payments checked:", len(payments))
print("Total validation checks:", len(checks))
print("Unique payment IDs:", len(seen_payment_ids))
print("Unique transaction references:", len(seen_references))
print("Failed checks:", failed_checks)

if failed_checks == 0:
    print("ALL PAYMENT DATA QUALITY CHECKS PASSED!")
else:
    raise SystemExit("PAYMENT DATA VALIDATION FAILED.")
