"""Create shop.db (SQLite) in the current directory with deterministic synthetic data."""
import random, sqlite3
from datetime import date, timedelta

rng = random.Random(2025)
db = sqlite3.connect("shop.db")
db.executescript("""
DROP TABLE IF EXISTS order_items; DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products; DROP TABLE IF EXISTS customers;
CREATE TABLE customers (id INTEGER PRIMARY KEY, name TEXT NOT NULL, country TEXT NOT NULL, signup_date TEXT NOT NULL);
CREATE TABLE products (id INTEGER PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL, list_price REAL NOT NULL);
CREATE TABLE orders (id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL REFERENCES customers(id),
                     order_date TEXT NOT NULL, status TEXT NOT NULL); -- status: completed, cancelled, refunded, pending
CREATE TABLE order_items (order_id INTEGER NOT NULL REFERENCES orders(id), product_id INTEGER NOT NULL REFERENCES products(id),
                          qty INTEGER NOT NULL, unit_price REAL NOT NULL); -- unit_price = price actually charged
""")
countries = ["UK", "France", "Germany", "Ireland", "Spain"]
for i in range(1, 41):
    d = date(2023, 1, 1) + timedelta(days=rng.randint(0, 700))
    db.execute("INSERT INTO customers VALUES (?,?,?,?)", (i, f"Customer {i:02d}", rng.choice(countries), d.isoformat()))
cats = {"Books": [8, 25], "Garden": [15, 120], "Kitchen": [10, 90], "Electronics": [40, 400]}
pid = 0
for cat, (lo, hi) in cats.items():
    for k in range(3):
        pid += 1
        db.execute("INSERT INTO products VALUES (?,?,?,?)", (pid, f"{cat} item {k + 1}", cat, round(rng.uniform(lo, hi), 2)))
prices = dict(db.execute("SELECT id, list_price FROM products"))
for oid in range(1, 451):
    d = date(2024, 6, 1) + timedelta(days=rng.randint(0, 578))
    status = rng.choices(["completed", "cancelled", "refunded", "pending"], [75, 10, 5, 10])[0]
    db.execute("INSERT INTO orders VALUES (?,?,?,?)", (oid, rng.randint(1, 40), d.isoformat(), status))
    for p in rng.sample(list(prices), rng.randint(1, 4)):
        price = round(prices[p] * rng.choice([1, 1, 1, 0.9, 0.8]), 2)
        db.execute("INSERT INTO order_items VALUES (?,?,?,?)", (oid, p, rng.randint(1, 3), price))
db.commit()
print("shop.db created")
