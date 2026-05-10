#!/usr/bin/env python3
"""
Generate realistic banking seed data for SQL portfolio project.
Outputs: 02_seed_data.sql with INSERT statements for all 4 tables.
"""

import random
from datetime import datetime, timedelta

random.seed(42)  # reproducible output

# ============================================================
# CONFIG
# ============================================================
NUM_BRANCHES = 50
NUM_CUSTOMERS = 1000
NUM_ACCOUNTS = 1500
NUM_TRANSACTIONS = 50000

# ============================================================
# REFERENCE DATA
# ============================================================
UK_CITIES_REGIONS = [
    ("London", "Greater London"), ("Manchester", "North West"), ("Birmingham", "West Midlands"),
    ("Leeds", "Yorkshire"), ("Glasgow", "Scotland"), ("Edinburgh", "Scotland"),
    ("Liverpool", "North West"), ("Newcastle", "North East"), ("Sheffield", "Yorkshire"),
    ("Bristol", "South West"), ("Nottingham", "East Midlands"), ("Cardiff", "Wales"),
    ("Belfast", "Northern Ireland"), ("Leicester", "East Midlands"), ("Coventry", "West Midlands"),
    ("Reading", "South East"), ("Oxford", "South East"), ("Cambridge", "East of England"),
    ("Brighton", "South East"), ("Southampton", "South East"),
]

GEOGRAPHIES = ["United Kingdom", "Ireland", "France"]

FIRST_NAMES_M = ["James", "John", "Robert", "Michael", "David", "William", "Richard", "Joseph",
                 "Thomas", "Charles", "Daniel", "Matthew", "Anthony", "Mark", "Paul", "Steven",
                 "Andrew", "Kenneth", "Joshua", "Kevin", "Brian", "Edward", "Ronald", "Timothy"]

FIRST_NAMES_F = ["Mary", "Patricia", "Jennifer", "Linda", "Elizabeth", "Barbara", "Susan",
                 "Jessica", "Sarah", "Karen", "Lisa", "Nancy", "Betty", "Helen", "Sandra",
                 "Donna", "Carol", "Ruth", "Sharon", "Michelle", "Laura", "Emily", "Kimberly"]

LAST_NAMES = ["Smith", "Jones", "Taylor", "Williams", "Brown", "Davies", "Evans", "Wilson",
              "Thomas", "Roberts", "Johnson", "Lewis", "Walker", "Robinson", "Wood", "Thompson",
              "White", "Watson", "Jackson", "Wright", "Green", "Harris", "Cooper", "King",
              "Lee", "Martin", "Clark", "Hall", "Allen", "Young", "Hughes", "Mitchell"]

ACCOUNT_TYPES = ["Current", "Savings", "ISA", "Credit Card", "Loan"]

TRANSACTION_TYPES = ["DEPOSIT", "WITHDRAWAL", "TRANSFER", "PAYMENT", "DIRECT_DEBIT", "CARD_PURCHASE"]

MERCHANT_CATEGORIES = ["Groceries", "Utilities", "Transport", "Restaurants", "Entertainment",
                       "Shopping", "Healthcare", "Travel", "Other", "Salary", "Rent",
                       "Subscriptions", "Insurance"]

# ============================================================
# DATE HELPERS
# ============================================================
def random_date(start, end):
    delta = end - start
    return start + timedelta(days=random.randint(0, delta.days))

def fmt_date(d):
    return d.strftime("%Y-%m-%d")

# ============================================================
# GENERATE BRANCHES
# ============================================================
def gen_branches():
    rows = []
    for i in range(1, NUM_BRANCHES + 1):
        city, region = random.choice(UK_CITIES_REGIONS)
        branch_name = f"{city} {random.choice(['Central', 'High Street', 'Square', 'Market', 'Cross', 'Bridge', 'Plaza'])}"
        opening_year = random.randint(1985, 2024)
        rows.append((i, branch_name, city, region, opening_year))
    return rows

# ============================================================
# GENERATE CUSTOMERS
# ============================================================
def gen_customers(num_branches):
    rows = []
    start = datetime(2018, 1, 1)
    end = datetime(2025, 12, 31)
    for i in range(1, NUM_CUSTOMERS + 1):
        gender = random.choice(["Male", "Female"])
        if gender == "Male":
            first = random.choice(FIRST_NAMES_M)
        else:
            first = random.choice(FIRST_NAMES_F)
        last = random.choice(LAST_NAMES)
        age = random.randint(18, 80)
        geography = random.choices(GEOGRAPHIES, weights=[80, 12, 8])[0]
        credit_score = random.randint(350, 850)
        tenure_years = random.randint(0, 15)
        join_date = random_date(start, end)
        branch_id = random.randint(1, num_branches)
        is_active = random.choices([1, 0], weights=[75, 25])[0]
        rows.append((i, first, last, age, gender, geography, credit_score,
                     tenure_years, fmt_date(join_date), branch_id, is_active))
    return rows

# ============================================================
# GENERATE ACCOUNTS
# ============================================================
def gen_accounts():
    rows = []
    # Each customer gets 1-3 accounts
    account_id = 1
    start = datetime(2018, 1, 1)
    end = datetime(2025, 12, 31)
    customer_account_map = {}

    for customer_id in range(1, NUM_CUSTOMERS + 1):
        num_accounts = random.choices([1, 2, 3], weights=[60, 30, 10])[0]
        customer_account_map[customer_id] = []
        for _ in range(num_accounts):
            if account_id > NUM_ACCOUNTS:
                break
            account_type = random.choice(ACCOUNT_TYPES)
            # Realistic balance ranges per account type
            if account_type == "Current":
                balance = round(random.uniform(0, 15000), 2)
            elif account_type == "Savings":
                balance = round(random.uniform(500, 100000), 2)
            elif account_type == "ISA":
                balance = round(random.uniform(1000, 20000), 2)
            elif account_type == "Credit Card":
                balance = round(random.uniform(-5000, 0), 2)
            else:  # Loan
                balance = round(random.uniform(-50000, -1000), 2)

            opened_date = random_date(start, end)
            status = random.choices(["ACTIVE", "DORMANT", "CLOSED"], weights=[85, 10, 5])[0]
            rows.append((account_id, customer_id, account_type, balance,
                         fmt_date(opened_date), status))
            customer_account_map[customer_id].append(account_id)
            account_id += 1
        if account_id > NUM_ACCOUNTS:
            break

    return rows, customer_account_map

# ============================================================
# GENERATE TRANSACTIONS
# ============================================================
def gen_transactions(accounts_list):
    rows = []
    start = datetime(2025, 1, 1)
    end = datetime(2025, 12, 31)
    active_account_ids = [a[0] for a in accounts_list if a[5] == "ACTIVE"]

    for txn_id in range(1, NUM_TRANSACTIONS + 1):
        account_id = random.choice(active_account_ids)
        txn_date = random_date(start, end)
        txn_type = random.choice(TRANSACTION_TYPES)

        # Realistic amount distributions per type
        if txn_type == "DEPOSIT":
            amount = round(random.uniform(50, 5000), 2)
            merchant = "Salary" if random.random() < 0.3 else None
            desc = "Salary credit" if merchant == "Salary" else "Cash deposit"
        elif txn_type == "WITHDRAWAL":
            amount = -round(random.uniform(20, 500), 2)
            merchant = None
            desc = "ATM withdrawal"
        elif txn_type == "TRANSFER":
            amount = round(random.choice([-1, 1]) * random.uniform(50, 3000), 2)
            merchant = None
            desc = "Account transfer"
        elif txn_type == "PAYMENT":
            amount = -round(random.uniform(10, 1500), 2)
            merchant = random.choice(MERCHANT_CATEGORIES)
            desc = f"Payment to {merchant.lower()}"
        elif txn_type == "DIRECT_DEBIT":
            amount = -round(random.uniform(20, 800), 2)
            merchant = random.choice(["Utilities", "Insurance", "Subscriptions", "Rent"])
            desc = f"DD {merchant.lower()}"
        else:  # CARD_PURCHASE
            amount = -round(random.uniform(5, 300), 2)
            merchant = random.choice(MERCHANT_CATEGORIES)
            desc = f"Card payment {merchant.lower()}"

        # Add some suspicious patterns (5% of records) for fraud detection queries
        if random.random() < 0.05:
            amount = -round(random.uniform(9500, 9999), 2)
            txn_type = "TRANSFER"
            merchant = "Other"
            desc = "Large transfer"

        rows.append((txn_id, account_id, fmt_date(txn_date), txn_type,
                     amount, merchant, desc))

    return rows

# ============================================================
# WRITE SQL FILE
# ============================================================
def sql_escape(val):
    if val is None:
        return "NULL"
    if isinstance(val, (int, float)):
        return str(val)
    return "'" + str(val).replace("'", "''") + "'"

def write_sql():
    print("Generating data...")
    branches = gen_branches()
    print(f"  Generated {len(branches)} branches")
    customers = gen_customers(NUM_BRANCHES)
    print(f"  Generated {len(customers)} customers")
    accounts, _ = gen_accounts()
    print(f"  Generated {len(accounts)} accounts")
    transactions = gen_transactions(accounts)
    print(f"  Generated {len(transactions)} transactions")

    with open("02_seed_data.sql", "w") as f:
        f.write("-- ============================================================\n")
        f.write("-- BANKING ANALYTICS — SEED DATA\n")
        f.write("-- ============================================================\n")
        f.write("-- Generated: May 2026\n")
        f.write("-- Records: 50 branches | 1,000 customers | 1,500 accounts | 50,000 transactions\n")
        f.write("-- Random seed: 42 (reproducible)\n")
        f.write("-- ============================================================\n\n")

        f.write("BEGIN TRANSACTION;\n\n")

        # Branches
        f.write("-- BRANCHES (50 rows)\n")
        for b in branches:
            vals = ", ".join(sql_escape(v) for v in b)
            f.write(f"INSERT INTO branches VALUES ({vals});\n")
        f.write("\n")

        # Customers
        f.write("-- CUSTOMERS (1,000 rows)\n")
        for c in customers:
            vals = ", ".join(sql_escape(v) for v in c)
            f.write(f"INSERT INTO customers VALUES ({vals});\n")
        f.write("\n")

        # Accounts
        f.write(f"-- ACCOUNTS ({len(accounts)} rows)\n")
        for a in accounts:
            vals = ", ".join(sql_escape(v) for v in a)
            f.write(f"INSERT INTO accounts VALUES ({vals});\n")
        f.write("\n")

        # Transactions
        f.write(f"-- TRANSACTIONS ({len(transactions)} rows)\n")
        for t in transactions:
            vals = ", ".join(sql_escape(v) for v in t)
            f.write(f"INSERT INTO transactions VALUES ({vals});\n")
        f.write("\n")

        f.write("COMMIT;\n")

    print(f"  Wrote 02_seed_data.sql")

if __name__ == "__main__":
    write_sql()
    print("Done.")
