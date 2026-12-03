import csv
import random

from datetime import datetime, timezone
from pathlib import Path
from faker import Faker


CUSTOMER_COUNT = 3000
RANDOM_SEED = 42

fake = Faker()
fake.seed_instance(RANDOM_SEED)

random_generator = random.Random(RANDOM_SEED)


PROJECT_ROOT = Path(__file__).resolve().parents[1]

OUTPUT_DIR = PROJECT_ROOT / "data" / "raw"
OUTPUT_FILE = OUTPUT_DIR / "customers.csv"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)



COLUMNS = [
    "customer_id",
    "email",
    "first_name",
    "last_name",
    "city",
    "country_code",
    "created_at",
    "is_active"
]


def generate_customer(customer_id):

    created_at = fake.date_time_between(
        start_date=datetime(2023, 1, 1, tzinfo=timezone.utc),
        end_date=datetime(2026, 10, 31, 23, 59, 59, tzinfo=timezone.utc),
        tzinfo=timezone.utc
    )

    return {
        "customer_id": customer_id,
        "email": fake.unique.email(),
        "first_name": fake.first_name(),
        "last_name": fake.last_name(),
        "city": fake.city(),
        "country_code": random_generator.choice([
            "PK", "US", "GB", "CA", "AU",
            "DE", "FR", "IN"
        ]),
        "created_at": created_at.isoformat(),
        "is_active": random_generator.choices(
            [True, False],
            weights=[95, 5]
        )[0]
    }


with OUTPUT_FILE.open(
    "w",
    newline="",
    encoding="utf-8"
) as csv_file:

    writer = csv.DictWriter(
        csv_file,
        fieldnames=COLUMNS
    )

    writer.writeheader()

    for customer_id in range(1, CUSTOMER_COUNT + 1):

        customer = generate_customer(customer_id)

        writer.writerow(customer)



print(f"Successfully generated {CUSTOMER_COUNT:,} customers.")

print(f"File location: {OUTPUT_FILE}")