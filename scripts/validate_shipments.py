
import csv
from pathlib import Path
from collections import Counter
from decimal import Decimal, InvalidOperation
from datetime import datetime


PROJECT_ROOT = Path(__file__).resolve().parents[1]
RAW_DIR = PROJECT_ROOT / "data" / "raw"

ORDERS_FILE = RAW_DIR / "orders.csv"
SHIPMENTS_FILE = RAW_DIR / "shipments.csv"

VALID_CARRIERS = {
    "DHL",
    "FedEx",
    "UPS",
    "USPS",
    "Aramex"
}

VALID_STATUSES = {
    "delivered",
    "in_transit"
}

ELIGIBLE_ORDER_STATUSES = {
    "shipped",
    "delivered",
    "returned"
}


def read_csv(file_path):
    with file_path.open("r", encoding="utf-8", newline="") as file:
        reader = csv.DictReader(file)
        columns = reader.fieldnames or []
        rows = list(reader)

    return columns, rows


def parse_timestamp(value):
    if not value:
        return None

    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None


for file_path in [ORDERS_FILE, SHIPMENTS_FILE]:
    if not file_path.exists():
        raise FileNotFoundError(f"File not found: {file_path}")


order_columns, orders = read_csv(ORDERS_FILE)
shipment_columns, shipments = read_csv(SHIPMENTS_FILE)


required_order_columns = {
    "order_id",
    "order_status",
    "order_ts"
}

required_shipment_columns = {
    "shipment_id",
    "order_id",
    "carrier",
    "shipped_at",
    "estimated_delivery_at",
    "delivered_at",
    "shipment_status",
    "shipping_cost"
}


if not required_order_columns.issubset(order_columns):
    raise ValueError("orders.csv is missing required columns.")

if not required_shipment_columns.issubset(shipment_columns):
    raise ValueError("shipments.csv is missing required columns.")

if not orders or not shipments:
    raise ValueError("One or more datasets are empty.")


order_map = {
    order["order_id"]: order
    for order in orders
}

if len(order_map) != len(orders):
    raise ValueError("Duplicate order IDs found.")

valid_order_ids = set(order_map)

eligible_order_ids = {
    order["order_id"]
    for order in orders
    if order["order_status"] in ELIGIBLE_ORDER_STATUSES
}


missing_value_count = 0
invalid_id_count = 0
duplicate_id_count = 0
invalid_reference_count = 0
ineligible_order_count = 0
invalid_carrier_count = 0
invalid_status_count = 0
status_mismatch_count = 0
invalid_cost_count = 0
invalid_shipped_timestamp_count = 0
invalid_estimated_timestamp_count = 0
invalid_delivered_timestamp_count = 0
missing_delivered_timestamp_count = 0
unexpected_delivered_timestamp_count = 0
shipped_before_order_count = 0
invalid_estimated_chronology_count = 0
invalid_delivery_chronology_count = 0

seen_shipment_ids = set()
shipment_order_counts = Counter()
shipment_status_counts = Counter()


for shipment in shipments:

    shipment_id = (shipment.get("shipment_id") or "").strip()
    order_id = (shipment.get("order_id") or "").strip()
    carrier = (shipment.get("carrier") or "").strip()
    shipped_text = (shipment.get("shipped_at") or "").strip()
    estimated_text = (shipment.get("estimated_delivery_at") or "").strip()
    delivered_text = (shipment.get("delivered_at") or "").strip()
    status = (shipment.get("shipment_status") or "").strip()
    shipping_cost_text = (shipment.get("shipping_cost") or "").strip()

    required_values = [
        shipment_id,
        order_id,
        carrier,
        shipped_text,
        estimated_text,
        status,
        shipping_cost_text
    ]

    missing_value_count += sum(
        1 for value in required_values if not value
    )

    if shipment_id:
        try:
            if int(shipment_id) <= 0:
                invalid_id_count += 1
        except ValueError:
            invalid_id_count += 1

        if shipment_id in seen_shipment_ids:
            duplicate_id_count += 1
        else:
            seen_shipment_ids.add(shipment_id)

    if order_id not in valid_order_ids:
        invalid_reference_count += 1
    else:
        shipment_order_counts[order_id] += 1

        order_status = order_map[order_id]["order_status"]

        if order_id not in eligible_order_ids:
            ineligible_order_count += 1

        expected_status = None

        if order_status == "shipped":
            expected_status = "in_transit"
        elif order_status in {"delivered", "returned"}:
            expected_status = "delivered"

        if expected_status and status != expected_status:
            status_mismatch_count += 1

    if carrier not in VALID_CARRIERS:
        invalid_carrier_count += 1

    shipment_status_counts[status] += 1

    if status not in VALID_STATUSES:
        invalid_status_count += 1

    try:
        shipping_cost = Decimal(shipping_cost_text)

        if not shipping_cost.is_finite() or shipping_cost < 0:
            raise InvalidOperation

    except (InvalidOperation, ValueError):
        invalid_cost_count += 1

    shipped_at = parse_timestamp(shipped_text)
    estimated_at = parse_timestamp(estimated_text)
    delivered_at = parse_timestamp(delivered_text)

    if shipped_text and shipped_at is None:
        invalid_shipped_timestamp_count += 1

    if estimated_text and estimated_at is None:
        invalid_estimated_timestamp_count += 1

    if status == "delivered":
        if not delivered_text:
            missing_delivered_timestamp_count += 1
        elif delivered_at is None:
            invalid_delivered_timestamp_count += 1

    elif status == "in_transit" and delivered_text:
        unexpected_delivered_timestamp_count += 1

    if order_id in order_map:
        order_at = parse_timestamp(order_map[order_id]["order_ts"])

        if shipped_at and order_at:
            if shipped_at < order_at:
                shipped_before_order_count += 1

    if shipped_at and estimated_at:
        if estimated_at <= shipped_at:
            invalid_estimated_chronology_count += 1

    if shipped_at and delivered_at:
        if delivered_at <= shipped_at:
            invalid_delivery_chronology_count += 1


eligible_orders_without_shipments = len(
    eligible_order_ids - set(shipment_order_counts)
)

orders_with_more_than_two_shipments = sum(
    1
    for count in shipment_order_counts.values()
    if count > 2
)

shipments_outside_target = (
    len(shipments) < 10000 or len(shipments) > 13000
)


checks = [
    ("Shipment records exist", 0 if shipments else 1),
    ("Missing required values", missing_value_count),
    ("Invalid shipment IDs", invalid_id_count),
    ("Duplicate shipment IDs", duplicate_id_count),
    ("Invalid order references", invalid_reference_count),
    ("Shipments linked to ineligible orders", ineligible_order_count),
    ("Eligible orders without shipments", eligible_orders_without_shipments),
    ("Orders with more than two shipments", orders_with_more_than_two_shipments),
    ("Invalid carriers", invalid_carrier_count),
    ("Invalid shipment statuses", invalid_status_count),
    ("Shipment status mismatches", status_mismatch_count),
    ("Invalid shipping costs", invalid_cost_count),
    ("Invalid shipped timestamps", invalid_shipped_timestamp_count),
    ("Invalid estimated delivery timestamps", invalid_estimated_timestamp_count),
    ("Invalid delivered timestamps", invalid_delivered_timestamp_count),
    ("Delivered shipments missing delivery timestamps", missing_delivered_timestamp_count),
    ("In-transit shipments with delivery timestamps", unexpected_delivered_timestamp_count),
    ("Shipments before order timestamps", shipped_before_order_count),
    ("Estimated delivery not after shipment", invalid_estimated_chronology_count),
    ("Delivery not after shipment", invalid_delivery_chronology_count),
    ("Shipment count outside project target", int(shipments_outside_target))
]


print("\n========== SHIPMENT DATA VALIDATION ==========")

print("Orders available:", len(orders))
print("Eligible orders:", len(eligible_order_ids))
print("Shipments checked:", len(shipments))

print("\n========== SHIPMENT STATUS BREAKDOWN ==========")

for status, count in sorted(shipment_status_counts.items()):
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

print("Total shipments checked:", len(shipments))
print("Total validation checks:", len(checks))
print("Unique shipment IDs:", len(seen_shipment_ids))
print("Orders with split shipments:", sum(
    1 for count in shipment_order_counts.values() if count > 1
))
print("Failed checks:", failed_checks)

if failed_checks == 0:
    print("ALL SHIPMENT DATA QUALITY CHECKS PASSED!")
else:
    raise SystemExit("SHIPMENT DATA VALIDATION FAILED.")
