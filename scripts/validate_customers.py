import csv
from pathlib import Path
 
PROJECT_ROOT = Path(__file__).resolve().parents[1]
CUSTOMER_FILE = PROJECT_ROOT / "data" / "raw" / "customers.csv"

EXPECTED_CUSTOMERS = 3000
 
with CUSTOMER_FILE.open("r", encoding="utf-8") as file:
    reader = csv.DictReader(file)
    customers = list(reader)

customer_ids = [row["customer_id"] for row in customers]
emails = [row["email"] for row in customers]

duplicate_ids = len(customer_ids) - len(set(customer_ids))
duplicate_emails = len(emails) - len(set(emails))
 
required_fields = [
    "customer_id",
    "email",
    "first_name",
    "last_name",
    "created_at"
]

missing_values = 0

for customer in customers:
    for field in required_fields:
        if not customer[field].strip():
            missing_values += 1
  
print(f"Total customers: {len(customers)}")
print(f"Duplicate IDs: {duplicate_ids}")
print(f"Duplicate emails: {duplicate_emails}")
print(f"Missing required values: {missing_values}")

if (
    len(customers) == EXPECTED_CUSTOMERS
    and duplicate_ids == 0
    and duplicate_emails == 0
    and missing_values == 0
):
    print("\nVALIDATION PASSED!")
else:
    print("\nVALIDATION FAILED!")