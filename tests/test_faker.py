from faker import Faker

fake = Faker()

fake.seed_instance(42)

for customer_id in range(1, 6):

    first_name = fake.first_name()
    last_name = fake.last_name()
    email = fake.email()
    city = fake.city()

    print(
        customer_id,
        first_name,
        last_name,
        email,
        city
    )