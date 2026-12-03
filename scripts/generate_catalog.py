import csv
import random

from datetime import datetime, timezone
from decimal import Decimal
from pathlib import Path
from faker import Faker


RANDOM_SEED = 42
PRODUCTS_PER_CATEGORY = 50

fake = Faker()
fake.seed_instance(RANDOM_SEED)

rng = random.Random(RANDOM_SEED)

 

PROJECT_ROOT = Path(__file__).resolve().parents[1]

OUTPUT_DIR = PROJECT_ROOT / "data" / "raw"
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

 

CATEGORY_DEFINITIONS = [
    (1, "Electronics",
     ["Bluetooth Speaker", "Wireless Headphones", "Digital Camera",
      "Smart Watch", "Power Bank", "LED Monitor", "Keyboard",
      "Wireless Mouse", "USB Hub", "Webcam"], 20, 800),

    (2, "Computers & Accessories",
     ["Laptop", "Laptop Stand", "Laptop Backpack", "SSD Drive",
      "Mechanical Keyboard", "Gaming Mouse", "Monitor Stand",
      "Webcam", "USB Hub", "Laptop Charger"], 15, 1500),

    (3, "Smartphones & Accessories",
     ["Smartphone", "Phone Case", "Screen Protector", "Fast Charger",
      "Wireless Earbuds", "USB-C Cable", "Phone Mount",
      "Portable Charger", "Phone Tripod", "Wireless Charger"], 5, 1200),

    (4, "Clothing",
     ["T-Shirt", "Jeans", "Hoodie", "Jacket", "Dress",
      "Sweater", "Polo Shirt", "Shorts", "Formal Shirt",
      "Tracksuit"], 10, 180),

    (5, "Footwear",
     ["Running Shoes", "Sneakers", "Formal Shoes", "Sandals",
      "Boots", "Slippers", "Loafers", "Training Shoes",
      "Hiking Shoes", "Canvas Shoes"], 15, 250),

    (6, "Home & Kitchen",
     ["Coffee Maker", "Blender", "Cookware Set", "Air Fryer",
      "Desk Lamp", "Storage Organizer", "Electric Kettle",
      "Dinner Set", "Vacuum Cleaner", "Water Bottle"], 8, 500),

    (7, "Beauty & Personal Care",
     ["Hair Dryer", "Skincare Set", "Electric Trimmer", "Perfume",
      "Facial Cleanser", "Hair Straightener", "Body Lotion",
      "Makeup Brush Set", "Shampoo Set", "Electric Toothbrush"], 5, 200),

    (8, "Sports & Outdoors",
     ["Yoga Mat", "Dumbbell Set", "Camping Tent", "Water Bottle",
      "Fitness Tracker", "Resistance Bands", "Cycling Helmet",
      "Tennis Racket", "Sleeping Bag", "Exercise Bench"], 8, 400),

    (9, "Books",
     ["Programming Book", "Business Book", "Science Book",
      "History Book", "Fiction Novel", "Data Engineering Guide",
      "Cookbook", "Biography", "Language Learning Book",
      "Mathematics Textbook"], 5, 100),

    (10, "Toys & Games",
     ["Board Game", "Building Blocks Set", "Puzzle",
      "Remote Control Car", "Doll", "Action Figure",
      "Card Game", "Educational Toy", "Outdoor Play Set",
      "Strategy Game"], 5, 150)
]

 

category_columns = [
    "category_id",
    "category_name"
]

category_file = OUTPUT_DIR / "categories.csv"

with category_file.open(
    "w", newline="", encoding="utf-8"
) as file:

    writer = csv.DictWriter(
        file,
        fieldnames=category_columns
    )

    writer.writeheader()

    for category_id, category_name, *_ in CATEGORY_DEFINITIONS:

        writer.writerow({
            "category_id": category_id,
            "category_name": category_name
        })



product_columns = [
    "product_id",
    "sku",
    "product_name",
    "category_id",
    "unit_price",
    "unit_cost",
    "is_active",
    "created_at"
]

product_file = OUTPUT_DIR / "products.csv"

product_id = 0

with product_file.open(
    "w", newline="", encoding="utf-8"
) as file:

    writer = csv.DictWriter(
        file,
        fieldnames=product_columns
    )

    writer.writeheader()

    for category_id, category_name, product_types, min_price, max_price in CATEGORY_DEFINITIONS:

        for item_number in range(1, PRODUCTS_PER_CATEGORY + 1):

            product_id += 1

            product_type = product_types[
                (item_number - 1) % len(product_types)
            ]

            model_number = (
                (item_number - 1) // len(product_types)
            ) + 1

            product_name = (
                f"{product_type} - Model {model_number:02d}"
            )

            unit_price = Decimal(
                str(rng.uniform(min_price, max_price))
            ).quantize(Decimal("0.01"))

            cost_percentage = Decimal(
                str(rng.uniform(0.45, 0.78))
            )

            unit_cost = (
                unit_price * cost_percentage
            ).quantize(Decimal("0.01"))

            created_at = fake.date_time_between(
                start_date=datetime(
                    2023, 1, 1, tzinfo=timezone.utc
                ),
                end_date=datetime(
                    2026, 10, 31, 23, 59, 59,
                    tzinfo=timezone.utc
                ),
                tzinfo=timezone.utc
            )

            writer.writerow({
                "product_id": product_id,
                "sku": f"NC-SKU-{product_id:05d}",
                "product_name": product_name,
                "category_id": category_id,
                "unit_price": unit_price,
                "unit_cost": unit_cost,
                "is_active": rng.choices(
                    [True, False],
                    weights=[95, 5]
                )[0],
                "created_at": created_at.isoformat()
            })


expected_products = (
    len(CATEGORY_DEFINITIONS) * PRODUCTS_PER_CATEGORY
)

print("CATALOG GENERATION COMPLETE")
print("---------------------------")
print(f"Categories generated: {len(CATEGORY_DEFINITIONS)}")
print(f"Products generated: {product_id}")
print(f"Expected products: {expected_products}")
print(f"Output directory: {OUTPUT_DIR}")