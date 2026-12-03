import csv
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parents[1]

RAW_DIR = PROJECT_ROOT / "data" / "raw"


with (RAW_DIR / "categories.csv").open(
    "r", encoding="utf-8"
) as file:
    categories = list(csv.DictReader(file))


with (RAW_DIR / "products.csv").open(
    "r", encoding="utf-8"
) as file:
    products = list(csv.DictReader(file))


print("CATALOG VALIDATION")
print("------------------")
print("Categories:", len(categories))
print("Products:", len(products))


category_ids = [
    row["category_id"] for row in categories
]

product_ids = [
    row["product_id"] for row in products
]

product_skus = [
    row["sku"] for row in products
]


duplicate_category_ids = (
    len(category_ids) - len(set(category_ids))
)

duplicate_product_ids = (
    len(product_ids) - len(set(product_ids))
)

duplicate_skus = (
    len(product_skus) - len(set(product_skus))
)


valid_category_ids = set(category_ids)

invalid_category_references = sum(
    1 for product in products
    if product["category_id"] not in valid_category_ids
)


print("\nDUPLICATE CHECKS")
print("----------------")
print("Duplicate category IDs:", duplicate_category_ids)
print("Duplicate product IDs:", duplicate_product_ids)
print("Duplicate SKUs:", duplicate_skus)

print("\nRELATIONSHIP CHECK")
print("------------------")
print("Invalid category references:", invalid_category_references)