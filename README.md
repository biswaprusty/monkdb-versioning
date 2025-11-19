# 📘 MonkDB Data Versioning & Safe Rollback System

*A Complete Beginner-Friendly Guide for Implementing Row-Level Version Control in PostgreSQL/MonkDB*

---

# 🚀 Overview

This project provides a **complete row-level data versioning and safe rollback system** for PostgreSQL (and MonkDB).
It tracks **every change** to your tables and gives you the ability to **view history** and **restore any row** to any previous version.

Perfect for:

* Auditing
* Financial systems
* Inventory & e-commerce
* Compliance & security logging
* Any CRUD application needing **data integrity** and **undo functionality**

This repository is designed to be **beginner friendly**, with clean SQL, organized scripts, and step-by-step documentation.

---

# ⭐ Features

### 🔹 Automatic Versioning

Every INSERT, UPDATE, DELETE is logged automatically using triggers.

### 🔹 Full Snapshots

Stores:

* `data_old` → previous state
* `data_new` → updated state
* `operation`
* `version`
* `changed_by`
* `changed_at`

### 🔹 Safe Rollback

A powerful function to restore any table row to any version:

* Does **NOT** delete the row
* Updates only changed columns
* Re-inserts missing rows
* Handles schema mismatches
* Protects foreign keys

### 🔹 Beginner-Friendly

Clear directory structure, scripts, documentation, and examples.

---

# 📁 Project Structure

```
monkdb-versioning/
│
├── sql/
│   ├── 01_schema.sql              # Create main & versioning tables
│   ├── 02_triggers.sql            # Triggers for versioning
│   ├── 03_policies.sql            # Permissions (optional)
│   ├── 04_rollback.sql            # Basic rollback
│   ├── 05_rollback_safe.sql       # SAFE rollback (recommended)
│   └── test_data.sql              # Demo dataset
│
├── scripts/
│   ├── setup.sh                   # Apply all SQL files
│   ├── version_query.sh           # Show history for a row
│   ├── rollback_example.sh        # Run rollback example
│
├── docs/
│   ├── versioning_overview.md     # Explanation of versioning logic
│   ├── limitations.md             # Things to consider
│   └── architecture.png           # Architecture diagram
│
└── README.md                      # This file
```

---

# 🛠 Prerequisites

* PostgreSQL (or MonkDB)
* Bash (Linux, Mac, WSL)
* Python 3 (optional)
* Git

---

# 🗄 PostgreSQL Setup (WSL/Ubuntu Example)

### Install Postgres

```bash
sudo apt update
sudo apt install -y postgresql postgresql-client
sudo systemctl enable --now postgresql
```

### Create admin user + database

```bash
sudo -u postgres psql -p 5433 -c "CREATE ROLE admin WITH LOGIN PASSWORD '162498';"
sudo -u postgres psql -p 5433 -c "CREATE DATABASE monkdb OWNER admin;"
```

*(Your Postgres may run on port 5432 or 5433.)*

---

# 🔧 Environment Setup (.env)

Create `.env`:

```
PGCONN="postgresql://admin:162498@localhost:5433/monkdb"
```

Load it:

```bash
export $(grep -v '^#' .env | xargs)
```

Check:

```bash
echo $PGCONN
```

---

# 🐍 Python Virtual Environment (Optional)

```bash
python3 -m venv venv
source venv/bin/activate
pip install psycopg2-binary python-dotenv
```

---

# 🚀 Running the Full System

### Step 1 — Make scripts executable

```bash
chmod +x scripts/*.sh
```

### Step 2 — Run full setup

This creates tables, triggers, functions, and loads sample data.

```bash
./scripts/setup.sh "$PGCONN"
```

Expected output:

```
---- applying 01_schema.sql ----
---- applying 02_triggers.sql ----
---- applying 03_policies.sql ----
---- applying 04_rollback.sql ----
---- applying 05_rollback_safe.sql ----
---- applying test_data.sql ----
Done.
```

---

# 📖 How Versioning Works

Whenever a row changes:

### INSERT

→ Only `data_new` is stored

### UPDATE

→ Stores both

* `data_old` (before update)
* `data_new` (after update)

### DELETE

→ Stores `data_old` (deleted row)

All logs go into `public.data_versions`:

| Column     | Description                     |
| ---------- | ------------------------------- |
| table_name | Which table changed             |
| row_id     | Which row changed               |
| operation  | INSERT/UPDATE/DELETE            |
| version    | Auto-incremented version number |
| data_old   | Snapshot before change          |
| data_new   | Snapshot after change           |
| changed_at | Timestamp                       |
| changed_by | User who made the change        |

---

# 🔍 Viewing Version History

Example: show all versions of row `id = 1` from table `items`:

```bash
./scripts/version_query.sh "$PGCONN" items 1
```

You’ll see something like:

| version | operation | changed_at | data_old | data_new |
| ------- | --------- | ---------- | -------- | -------- |

---

# 🔄 Safe Rollback

The recommended rollback function:

```
rollback_to_version_safe(table, row_id, version)
```

### Example:

Rollback item with ID = 1 to version = 2:

```bash
psql "$PGCONN" -c "SELECT rollback_to_version_safe('items',1,2);"
```

### What this does:

✔ Does NOT delete the row
✔ Updates only changed columns
✔ Inserts the row if it no longer exists
✔ Prevents constraint violations
✔ Uses JSON snapshot to restore accurately
✔ Returns a clear message:

Example output:

```
updated items id=1 to version=2 (updated columns: name, description, price)
```

---

# 🧪 Full Rollback Test

### 1) View history

```bash
./scripts/version_query.sh "$PGCONN" items 1
```

### 2) Apply rollback

```bash
psql "$PGCONN" -c "SELECT rollback_to_version_safe('items',1,1);"
```

### 3) Verify

```bash
psql "$PGCONN" -c "SELECT * FROM items WHERE id=1;"
```

---

# 🧭 Architecture Diagram

Stored at:

```
docs/architecture.png
```

This diagram illustrates:

**CRUD Operation → Trigger → data_versions → rollback_to_version_safe → Main Table Restored**

---

# ⚠ Common Issues & Fixes

### ❌ permission denied for schema public

Grant permissions:

```bash
sudo -u postgres psql -p 5433 -c "GRANT CREATE ON SCHEMA public TO admin;"
sudo -u postgres psql -p 5433 -c "GRANT USAGE ON SCHEMA public TO admin;"
```

### ❌ relation "data_versions" does not exist

Cause: SQL executed on wrong DB.
Fix: run setup again on correct DB.

### ❌ connection refused on port 5432

Use correct port (5433 on WSL):

```
PGCONN="postgresql://admin:162498@localhost:5433/monkdb"
```

---

# 🚢 Production Notes

* Add indexes to `data_versions` for high traffic
* Partition large history tables
* Use SSL for remote DB access
* Backup before rollback operations
* Add automated cleanup policies
* Use role-based access
* Avoid SUPERUSER roles
* Use migrations for schema changes

---

# 🤝 Contributing

Contributions are welcome!
Feel free to open issues or submit PRs.

---

# 📜 License

MIT License

---

# 🎉 Final Notes

This repository demonstrates a **fully working, safe, scalable data versioning and rollback system** suitable for real applications.
