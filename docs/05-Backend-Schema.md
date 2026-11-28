# 05 · Backend Schema: FlyAsh

| | |
|---|---|
| **Document** | Database schema + API data contracts |
| **Version** | 1.0 |
| **Date** | 2026-11-08 |
| **Database** | MariaDB (dev: XAMPP 10.4+, prod: 11.4 LTS), `utf8mb4_unicode_ci` |
| **Related docs** | 01-PRD (business rules §6) · 02-TRD (API standards §4) |

---

## 1. Conventions

| Item | Rule |
|---|---|
| Primary key | `id CHAR(36)` UUID v7, set by the app before insert (`withUuid` mixin in `app/models/mixins`). Time ordered, so `ORDER BY id` is creation order. Exception: `auth_access_tokens.id` stays `INT AUTO_INCREMENT` because the Adonis token value embeds it |
| Names | `snake_case`, plural tables, FK = `<singular>_id` |
| Money | `DECIMAL(12,2)`, never FLOAT. Max ₹9,99,99,99,999.99 |
| Quantity | `DECIMAL(12,2)` |
| Dates | `DATE` for business dates (sale date, attendance date …) in factory local time (IST), returned as `YYYY-MM-DD` strings (never timezone-converted; see 02-TRD §4.3) |
| Timestamps | `created_at`, `updated_at` as `DATETIME`, stored in **UTC** |
| Enums | `VARCHAR(20)` + validation in VineJS (easier to change than MariaDB `ENUM`) |
| Booleans | `TINYINT(1)` (`is_active`) |
| Foreign keys | `ON DELETE RESTRICT ON UPDATE CASCADE`, except child rows of a sale (`CASCADE`) |
| Audit | `created_by CHAR(36) NULL → users.id` on business tables (hidden in JSON; the `creator` relation is serialized as `created_by: { id, name }`) |
| Soft delete | `deleted_at` on `sales`. `is_active` on master data |
| Migrations | One Lucid migration per table. Schema changes only via new migrations |

`adonis_schema` and `adonis_schema_versions` are created by Lucid automatically. The login rate limiter uses the **memory store** (one API process), so it needs no table.

## 2. Entity Relationship Diagram

```mermaid
erDiagram
    users ||--o{ auth_access_tokens : has
    users ||--o{ password_reset_otps : has
    users ||--o{ users : "created_by"
    customers ||--o{ sales : places
    sales ||--|{ sale_items : contains
    sales ||--o{ sale_payments : receives
    sales ||--o{ sale_deliveries : "delivered in"
    sale_deliveries ||--|{ sale_delivery_items : carries
    sale_items ||--o{ sale_delivery_items : "delivered as"
    products ||--o{ sale_items : "sold as"
    labours ||--o{ attendances : has
    users ||--o{ sales : "created_by"
    users ||--o{ expenses : "created_by"
    suppliers ||--o{ purchases : supplies
    purchases ||--|{ purchase_items : contains
    purchases ||--o{ purchase_payments : "paid by"
    raw_materials ||--o{ purchase_items : "bought as"
    users ||--o{ purchases : "created_by"
```

All tables: `users` · `auth_access_tokens` · `password_reset_otps` · `factory_settings` · `products` · `customers` · `sales` · `sale_items` · `sale_payments` · `sale_deliveries` · `sale_delivery_items` · `labours` · `attendances` · `expenses` · `app_versions` · `suppliers` · `raw_materials` · `purchases` · `purchase_items` · `purchase_payments`

---

## 3. Tables

### 3.1 `users`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(100) | no | | |
| phone | VARCHAR(15) | no | | **unique**, 10 digits, login id |
| email | VARCHAR(150) | yes | NULL | **unique**, login id + OTP reset |
| password | VARCHAR(255) | no | | scrypt hash |
| locale | VARCHAR(5) | no | 'en' | `en` · `bn`. Language for emails and API messages (when no `Accept-Language` header) |
| theme_mode | VARCHAR(10) | no | 'system' | `system` · `light` · `dark` |
| accent_color | VARCHAR(20) | no | 'brick' (migration 0026; was 'blue') | `blue` · `brick` · `emerald` · `violet` · `slate` (04-UI-UX §5.2) |
| is_active | TINYINT(1) | no | 1 | |
| last_login_at | DATETIME | yes | NULL | |
| created_by | CHAR(36) FK → users.id | yes | NULL | NULL for the first user |
| created_at / updated_at | DATETIME | no | | |

### 3.2 `auth_access_tokens` *(standard @adonisjs/auth table)*

| Column | Type | Null | Notes |
|---|---|---|---|
| id | INT UNSIGNED PK | | | AUTO_INCREMENT (library) |
| tokenable_id | CHAR(36) FK → users.id | no | `ON DELETE CASCADE` |
| type | VARCHAR(255) | no | `auth_token` |
| name | VARCHAR(255) | yes | Device name (e.g. "Android", "Windows", "Web") |
| hash | VARCHAR(255) | no | **unique**, hash of the token |
| abilities | TEXT | no | `["*"]` |
| last_used_at | DATETIME | yes | |
| expires_at | DATETIME | yes | Always **NULL** (no expiry) |
| created_at / updated_at | DATETIME | yes | |

### 3.3 `password_reset_otps`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | Put inside the signed reset token as `otp_id` |
| user_id | CHAR(36) FK → users.id | no | | `ON DELETE CASCADE`, index |
| otp_hash | VARCHAR(255) | no | | Hash of the 6-digit OTP |
| attempts | TINYINT UNSIGNED | no | 0 | Deleted at 5 |
| expires_at | DATETIME | no | | now + 10 min |
| verified_at | DATETIME | yes | NULL | Set when the OTP is correct |
| created_at / updated_at | DATETIME | no | | |

The row is deleted after a successful reset, so the reset token is single use. Older rows for the same user are deleted when a new OTP is requested.

### 3.4 `factory_settings` *(always exactly 1 row, id = 1)*

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| factory_name | VARCHAR(150) | no | 'My Brick Factory' | App header, receipts, OTP email |
| owner_name | VARCHAR(100) | yes | NULL | |
| phone | VARCHAR(15) | yes | NULL | |
| email | VARCHAR(150) | yes | NULL | |
| address | VARCHAR(500) | yes | NULL | |
| gst_number | VARCHAR(15) | yes | NULL | Optional GSTIN (e.g. `19ABCDE1234F1Z5`), upper case; printed on receipts (migration 0027) |
| invoice_prefix | VARCHAR(10) | no | 'INV-' | |
| last_invoice_no | INT UNSIGNED | no | 0 | Counter for invoice numbers; locked (`FOR UPDATE`) and +1 inside the sale transaction |
| purchase_prefix | VARCHAR(10) | no | 'PUR-' | Purchase number prefix, editable in Settings → Factory profile (migration 0032) |
| last_purchase_no | INT UNSIGNED | no | 0 | Counter for purchase numbers; locked (`FOR UPDATE`) and +1 inside the purchase transaction, like `last_invoice_no` (migration 0032) |
| updated_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.5 `products`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(100) | no | | **unique** |
| default_price | DECIMAL(12,2) | no | 0.00 | Selling price per unit |
| notes | VARCHAR(500) | yes | NULL | |
| is_active | TINYINT(1) | no | 1 | index |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.6 `customers`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(100) | no | | index |
| phone | VARCHAR(15) | yes | NULL | Optional; **unique** when given (migration 0022) |
| address | VARCHAR(500) | yes | NULL | |
| is_active | TINYINT(1) | no | 1 | |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

Customer totals (`total_sales`, `total_paid`, `total_due`, `booking_due`, `sales_count`) are **calculated** from `sales` in queries, not stored: delivered sales and open bookings (see 4.3).

### 3.7 `sales`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| invoice_no | VARCHAR(20) | yes | NULL | **unique**. `invoice_prefix + LPAD(last_invoice_no + 1, 6, '0')` → `INV-000001` (ids are UUIDs, so the number comes from the settings counter) |
| type | VARCHAR(20) | no | | `instant` · `booking` |
| status | VARCHAR(20) | no | | `booked` · `delivered` · `cancelled` (instant → `delivered`) |
| customer_id | CHAR(36) FK → customers.id | no | | index |
| sale_date | DATE | no | | The day the sale or booking was made |
| delivered_date | DATE | yes | NULL | Date it was delivered (instant: = `sale_date`). **Used by all sales reports** |
| subtotal | DECIMAL(12,2) | no | 0.00 | Σ `sale_items.line_total` |
| transport_charge | DECIMAL(12,2) | no | 0.00 | |
| discount | DECIMAL(12,2) | no | 0.00 | |
| tax_percent | DECIMAL(5,2) | no | 0.00 | 0–100, of (subtotal + transport − discount) (migration 0021) |
| tax_amount | DECIMAL(12,2) | no | 0.00 | Rounded to paise. total = subtotal + transport − discount + tax |
| total | DECIMAL(12,2) | no | 0.00 | `subtotal + transport_charge − discount` |
| paid_amount | DECIMAL(12,2) | no | 0.00 | Σ `sale_payments.amount` |
| due_amount | DECIMAL(12,2) | no | 0.00 | `total − paid_amount` |
| payment_status | VARCHAR(20) | no | 'due' | `paid` · `partial` · `due` |
| notes | VARCHAR(1000) | yes | NULL | |
| cancelled_at | DATETIME | yes | NULL | |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |
| deleted_at | DATETIME | yes | NULL | Soft delete. All queries filter `deleted_at IS NULL` |

**Indexes:** `(status, delivered_date)`, `(payment_status)`, `(sale_date)`, `(customer_id)`, `(deleted_at)`; since migration 0028 also `(deleted_at, sale_date, id)` (the sales list), `(type, sale_date)` (Instant / Booking tabs) and `(customer_id, status)` (a customer's sales and dues). Migration 0030 removes the unused planned-delivery fields.

**More indexes (migration 0028, 2026-11-16)** — each matches a list or report query: `sale_payments (sale_id, payment_date)`, `expenses (category, expense_date)`, `labours (created_at)`, `labours (joining_date, left_date)` (who works on a date), `products (created_at)`, `users (created_at)` (lists newest first), `customers (is_active, created_at)`.

**Newest-first indexes (migration 0033, 2026-11-29)** — every list now sorts by `created_at desc, id desc`: `sales (deleted_at, created_at)`, `purchases (deleted_at, created_at)`, `expenses (created_at)`, `suppliers (created_at)`, `raw_materials (created_at)`.
`total`, `tax_amount`, `paid_amount`, `due_amount` and `payment_status` are written **only** by `SaleService.recalculate()`.

### 3.8 `sale_items`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| sale_id | CHAR(36) FK → sales.id | no | | `ON DELETE CASCADE`, index |
| product_id | CHAR(36) FK → products.id | no | | index |
| product_name | VARCHAR(100) | no | | Snapshot (receipt stays the same if the product is renamed) |
| quantity | DECIMAL(12,2) | no | | > 0 |
| unit_price | DECIMAL(12,2) | no | | Snapshot, editable in the sale form |
| line_total | DECIMAL(12,2) | no | | `quantity × unit_price` |
| delivered_quantity | DECIMAL(12,2) | no | 0.00 | Σ of this item in `sale_delivery_items` (migration 0029). Instant sale: = `quantity`. Cannot exceed `quantity`; an edit cannot lower `quantity` below it |
| created_at / updated_at | DATETIME | no | | |

### 3.9 `sale_payments`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| sale_id | CHAR(36) FK → sales.id | no | | `ON DELETE CASCADE`, index |
| amount | DECIMAL(12,2) | no | | > 0, cannot make paid > total |
| payment_date | DATE | no | | index (collections report) |
| method | VARCHAR(20) | no | 'cash' | `cash` · `upi` · `bank` · `other` |
| note | VARCHAR(500) | yes | NULL | |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.9a `sale_deliveries` (migration 0029)

One (partial) delivery of a booking. A booking of 500 delivered as 100 + 250 + 150 has three rows; when nothing is left the sale becomes `delivered` and `sales.delivered_date` = the last delivery date.

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| sale_id | CHAR(36) FK → sales.id | no | | `ON DELETE CASCADE`, index `(sale_id, delivered_date)` |
| delivered_date | DATE | no | | index (sales reports) |
| amount | DECIMAL(12,2) | no | | This delivery's share of `sales.total` (with tax): Σ line totals × total ÷ subtotal; the last delivery takes the rest so the shares add up to the total |
| note | VARCHAR(500) | yes | NULL | |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.9b `sale_delivery_items` (migration 0029)

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| sale_delivery_id | CHAR(36) FK → sale_deliveries.id | no | | `ON DELETE CASCADE`, index |
| sale_item_id | CHAR(36) FK → sale_items.id | no | | `ON DELETE CASCADE`, index |
| quantity | DECIMAL(12,2) | no | | > 0, ≤ what is left of the item |
| line_total | DECIMAL(12,2) | no | | `quantity × sale_items.unit_price` |

Backfill in 0029: instant sales get `delivered_quantity = quantity`; each already delivered booking gets one delivery for everything on its `delivered_date`.

### 3.10 `labours`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(100) | no | | index |
| phone | VARCHAR(15) | yes | NULL | |
| address | VARCHAR(500) | yes | NULL | |
| joining_date | DATE | no | | |
| left_date | DATE | yes | NULL | Set on deactivate |
| is_active | TINYINT(1) | no | 1 | index |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.11 `attendances`

A row means the labour was **present** that day. No row means absent (there is no half day).

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| labour_id | CHAR(36) FK → labours.id | no | | |
| date | DATE | no | | ≤ today |
| created_by | CHAR(36) FK → users.id | yes | NULL | Last user who saved this day |
| created_at / updated_at | DATETIME | no | | |

**Unique:** `(labour_id, date)`. **Index:** `(date)`. "Not marked" = no row.

Products have no unit (migration 0024) and no cost (migration 0025): a product is a name and a price. Sales keep no cost or per-sale profit; net profit = sales with tax − expenses (§4.2).

### 3.12 (removed) `labour_advances`

Dropped by migration 0023.

### 3.13 (removed) `wage_payments`

Dropped by migration 0031 (2026-11-27), together with the `wage_type` / `wage_amount` columns on `labours` and `attendances`. The app records attendance only; wages are paid outside the app.

### 3.14 (removed) `expense_categories`

Dropped by migration 0020. An expense's category is now plain text on the expense (below), so the user can type any category. Suggestions come from the categories used before, then the defaults: Labour Tiffin · Diesel · Fly Ash · Cement · Stone Dust · Machine Repair · Electricity Bill · Transport · Others. A default is skipped when a used category already starts with it ("Diesel / Fuel" used before → no extra "Diesel").

### 3.15 `expenses`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| category | VARCHAR(60) | no | | Free text, index. Extra spaces removed; the spelling already used is kept ("labour tiffin" → "Labour Tiffin") |
| expense_date | DATE | no | | index |
| amount | DECIMAL(12,2) | no | | > 0 |
| note | VARCHAR(500) | yes | NULL | |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

### 3.16 `app_versions`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| platform | VARCHAR(20) | no | | `android` · `windows` · `web` |
| version_name | VARCHAR(20) | no | | `1.2.0` |
| build_number | INT UNSIGNED | no | | `12` |
| min_supported_build | INT UNSIGNED | no | | Builds below this are forced to update |
| download_url | VARCHAR(500) | yes | NULL | NULL for web |
| release_notes | TEXT | yes | NULL | |
| is_active | TINYINT(1) | no | 1 | |
| created_at / updated_at | DATETIME | no | | |

**Unique:** `(platform, build_number)`. The latest = highest active `build_number` for the platform.

### 3.17 `suppliers` (migration 0032)

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(150) | no | | |
| phone | VARCHAR(15) | yes | NULL | Unique when present |
| address | VARCHAR(500) | yes | NULL | |
| notes | TEXT | yes | NULL | |
| is_active | TINYINT(1) | no | 1 | Inactive suppliers are hidden from the picker |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

Supplier due is **not stored**. It is calculated from purchases (§4.5).

### 3.18 `raw_materials` (migration 0032)

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| name | VARCHAR(100) | no | | Unique (e.g. Fly Ash, Cement, Stone Dust; these 3 are added by the migration) |
| default_price | DECIMAL(12,2) | no | 0.00 | Pre-filled on the purchase form, can be changed per line |
| is_active | TINYINT(1) | no | 1 | |
| created_at / updated_at | DATETIME | no | | |

There is no unit: like products, the quantity is just a number.

### 3.19 `purchases` (migration 0032)

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | app | |
| purchase_no | VARCHAR(20) | no | | Unique, e.g. `PUR-000001` (`purchase_prefix` + `last_purchase_no`) |
| supplier_id | CHAR(36) FK → suppliers.id | no | | |
| purchase_date | DATE | no | | Business date (factory's today by default). A purchase is always "received" on this date |
| subtotal | DECIMAL(12,2) | no | 0.00 | Σ line_total |
| transport_charge | DECIMAL(12,2) | no | 0.00 | |
| discount | DECIMAL(12,2) | no | 0.00 | |
| tax_percent | DECIMAL(5,2) | no | 0.00 | |
| tax_amount | DECIMAL(12,2) | no | 0.00 | |
| total | DECIMAL(12,2) | no | 0.00 | |
| paid_amount | DECIMAL(12,2) | no | 0.00 | Σ payments |
| due_amount | DECIMAL(12,2) | no | 0.00 | total − paid |
| payment_status | ENUM('paid','partial','due') | no | 'due' | |
| notes | TEXT | yes | NULL | Bill / challan number can go here |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |
| deleted_at | DATETIME | yes | NULL | Soft delete, like sales |

**Indexes:** `(purchase_date)`, `(supplier_id, purchase_date)`, `(payment_status)`, `(deleted_at, created_at)` (migration 0033, for the newest-first list).

Unlike sales, purchases have no bookings, deliveries, cancel or close, and no stock tracking.

### 3.20 `purchase_items` (migration 0032)

| Column | Type | Null | Notes |
|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | |
| purchase_id | CHAR(36) FK → purchases.id (cascade) | no | |
| raw_material_id | CHAR(36) FK → raw_materials.id | no | |
| raw_material_name | VARCHAR(100) | no | Snapshot |
| quantity | DECIMAL(12,2) | no | > 0 |
| unit_price | DECIMAL(12,2) | no | ≥ 0 |
| line_total | DECIMAL(12,2) | no | quantity × unit_price |

### 3.21 `purchase_payments` (migration 0032)

| Column | Type | Null | Notes |
|---|---|---|---|
| id | CHAR(36) PK (UUID v7) | | |
| purchase_id | CHAR(36) FK → purchases.id (cascade) | no | |
| amount | DECIMAL(12,2) | no | > 0, not more than the current due |
| payment_date | DATE | no | Not before the purchase date, not in the future |
| method | ENUM('cash','upi','bank','other') | no | Same as sale payments |
| note | VARCHAR(255) | yes | |
| created_by | CHAR(36) FK → users.id | yes | |
| created_at / updated_at | DATETIME | no | | 

---

## 4. Key Calculations (server)

### 4.1 `SaleService.recalculate(sale)`, run in the same transaction after any item or payment change

```
for each item: line_total = quantity × unit_price
subtotal    = Σ line_total
total       = subtotal + transport_charge − discount          (reject if < 0)
paid_amount = Σ payments.amount                               (reject if > total)
due_amount  = total − paid_amount
payment_status = paid_amount = 0 ? 'due' : (due_amount = 0 ? 'paid' : 'partial')
```

### 4.2 Net profit for a period

```
sales        = Σ sales.total (with tax)   WHERE type='instant' AND status='delivered' AND deleted_at IS NULL AND sale_date BETWEEN from AND to
             + Σ sale_deliveries.amount   (bookings, sale not deleted or cancelled) WHERE delivered_date BETWEEN from AND to
             -- each partial delivery counts on its own date (since 2026-11-27)
purchases    = Σ purchases.total WHERE deleted_at IS NULL AND purchase_date BETWEEN from AND to
expenses     = Σ expenses.amount WHERE expense_date BETWEEN from AND to
net_profit   = sales − purchases − expenses
```

Purchases count on the **purchase date** at their full total (paid or not), the same way sales count on the delivered date and not on the payment date. Deleted purchases do not count.

> **No double counting:** record raw materials (Fly Ash, Cement, Stone Dust) as purchases, not as expenses. Expense categories are free text, so nothing blocks them, but the same bill must not be entered in both places. Old expense rows stay as they are, so past months do not change.

### 4.3 Customer due

```
total_due   = Σ sales.due_amount WHERE customer_id = :id AND status IN ('delivered','booked') AND deleted_at IS NULL
booking_due = Σ sales.due_amount WHERE customer_id = :id AND status = 'booked' AND deleted_at IS NULL
              -- the part of total_due on open bookings (delivered due = total_due − booking_due)
sales_count = COUNT(sales)       with the same filter
-- open bookings count (their due is owed on delivery); cancelled and deleted sales do not.
-- The same rule is used for the dashboard's total_due and the dues report.

```

### 4.4 `PurchaseService.recalculate(purchase)`, run in the same transaction after any item or payment change

```
line_total     = quantity × unit_price
subtotal       = Σ line_total
taxable        = subtotal + transport_charge − discount      -- reject if < 0
tax_amount     = round(taxable × tax_percent / 100, 2)
total          = taxable + tax_amount
paid_amount    = Σ purchase_payments.amount                  -- reject if > total
due_amount     = total − paid_amount
payment_status = paid_amount = 0 ? 'due' : (due_amount = 0 ? 'paid' : 'partial')
```

Purchase rules:

- **Create:** `supplier_id`, or `new_supplier { name, phone? }` created in the same transaction. A date, ≥ 1 item, optional transport, discount and tax, and an optional first payment `payment { amount, method, note? }`. Paying nothing is allowed (status `due`).
- **Edit:** items, charges, date, supplier and notes can change. The new total cannot be lower than what is already paid (400, `purchases.payments_over_total`).
- **Payments:** add one while due > 0 (amount ≤ due), or delete one. Each change recalculates the purchase.
- **Delete purchase:** soft delete (`deleted_at`). It leaves the lists, the supplier due and the net profit.
- **Delete supplier:** only when it has no purchases, otherwise 409 (deactivate it instead).
- **Delete raw material:** only when no purchase uses it, otherwise 409.
- Every write runs in one transaction and ends with `recalculate`; the purchase number is taken from `factory_settings.last_purchase_no` (`FOR UPDATE`, +1).

### 4.5 Supplier due

```
supplier_due       = Σ purchases.due_amount WHERE supplier_id = :id AND deleted_at IS NULL
total_supplier_due = the same over all suppliers            -- dashboard card
```

---

## 5. API Data Contracts

All responses use the envelope from 02-TRD §4.2: `{ success, status_code, message, data }`. The objects below show what goes inside `data` (a single object, or each element of `data.items` in paginated lists). Money is a string with 2 decimals.

### 5.1 Auth & profile

| Endpoint | Request body | `data` |
|---|---|---|
| `POST /auth/login` | `{ login, password }` (login = phone or email) | `{ token, user: User }` |
| `GET /auth/me` | — | `User` |
| `PUT /auth/me` | `{ name, phone, email? }` | `User` |
| `PUT /auth/password` | `{ current_password, password, password_confirmation }` | `null` |
| `PUT /auth/preferences` | `{ locale?, theme_mode?, accent_color? }` (only the fields sent change) | `User` |
| `POST /auth/logout` | — | `null` |
| `POST /auth/forgot-password` | `{ email }` | `null` |
| `POST /auth/verify-otp` | `{ email, otp }` | `{ reset_token }` |
| `POST /auth/reset-password` | `{ reset_token, password, password_confirmation }` | `null` |

```jsonc
// User
{ "id": 1, "name": "Rahim Sheikh", "phone": "9876543210", "email": "rahim@gmail.com",
  "locale": "en", "theme_mode": "system", "accent_color": "blue", "is_active": true, "last_login_at": "2026-11-08T05:10:00.000Z", "created_at": "2026-11-01T04:00:00.000Z" }
```

### 5.2 Users

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /users?page&limit&search&active` | — | Paginated `User` (excludes the current user) |
| `POST /users` | `{ name, phone, email?, password, locale? }` | `User` |
| `GET /users/:id` · `PUT /users/:id` | `{ name, phone, email? }` | `User` |
| `PATCH /users/:id/status` | `{ is_active }` | `User` |
| `PUT /users/:id/password` | `{ password, password_confirmation }` | `null` |

### 5.3 Products

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /products?page&limit&search&active` | — | Paginated `Product` |
| `POST /products` · `PUT /products/:id` | `{ name, default_price, notes? }` | `Product` |
| `PATCH /products/:id/status` | `{ is_active }` | `Product` |
| `DELETE /products/:id` | — | `null` (409 if used in a sale) |

```jsonc
// Product
{ "id": 3, "name": "Fly Ash Brick 9×4×3",
  "default_price": "6.50", "notes": null, "is_active": true }
```

### 5.4 Customers

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /customers?page&limit&search&has_due` | — | Paginated `Customer` |
| `POST /customers` · `PUT /customers/:id` | `{ name, phone, address? }` | `Customer` (422 on duplicate phone, with `existing_customer_id` in the error) |
| `GET /customers/:id` | — | `Customer` |
| `DELETE /customers/:id` | — | `null` (409 if they have sales) |
| `GET /customers/:id/sales?page&limit` | — | Paginated `SaleListItem` |

```jsonc
// Customer
{ "id": 12, "name": "Rahim Traders", "phone": "9876543210", "address": "Barasat, North 24 Pgs",
  "is_active": true, "total_sales": "185000.00", "total_paid": "180500.00", "total_due": "4500.00" }
```

### 5.5 Sales

**Create / update body**

```jsonc
{
  "type": "booking",                       // instant | booking
  "customer_id": 12,                       // OR "new_customer": { "name", "phone", "address" }
  "sale_date": "2026-11-08",
  "items": [
    { "product_id": 3, "quantity": "5000", "unit_price": "6.50" }
  ],
  "transport_charge": "1500.00",
  "discount": "500.00", "tax_percent": "0.00", "tax_amount": "0.00",
  "payment": { "amount": "10000.00", "method": "upi", "note": "Advance" },   // create only, optional
  "notes": "Deliver before noon"
}
```

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /sales?page&limit&search&type&status&from&to` | — | Paginated `SaleListItem` (`status` filter accepts `paid`/`partial`/`due`/`booked`/`cancelled`) |
| `POST /sales` | body above | `Sale` |
| `GET /sales/:id` | — | `Sale` |
| `PUT /sales/:id` | body above without `payment` | `Sale` |
| `DELETE /sales/:id` | — | `null` (soft delete) |
| `POST /sales/:id/deliver` | `{ delivered_date }` | `Sale` (delivers everything left as one delivery) |
| `POST /sales/:id/deliveries` | `{ delivered_date?, note?, items: [{ sale_item_id, quantity }] }` | `Sale` |
| `DELETE /sales/:id/deliveries/:deliveryId` | — | `Sale` |
| `POST /sales/:id/close` | — | `Sale` (booking ends at what was delivered; the bill shrinks) |
| `POST /sales/:id/cancel` | — | `Sale` (400 if it has payments) |
| `POST /sales/:id/payments` | `{ amount, payment_date, method, note? }` | `Sale` |
| `DELETE /sales/:id/payments/:paymentId` | — | `Sale` |

```jsonc
// SaleListItem
{ "id": 101, "invoice_no": "INV-000101", "type": "booking", "status": "booked", "payment_status": "partial",
  "customer": { "id": 12, "name": "Rahim Traders", "phone": "9876543210" },
  "sale_date": "2026-11-08", "delivered_date": null,
  "total": "33500.00", "paid_amount": "10000.00", "due_amount": "23500.00" }

// Sale = SaleListItem + 
{ "subtotal": "32500.00", "transport_charge": "1500.00", "discount": "500.00",
  "notes": "Deliver before noon",
  "items": [ { "id": 1, "product_id": 3, "product_name": "Fly Ash Brick 9×4×3",
               "quantity": "5000.00", "delivered_quantity": "2000.00", "unit_price": "6.50",
               "line_total": "32500.00" } ],
  "deliveries": [ { "id": 4, "delivered_date": "2026-11-10", "amount": "13400.00", "note": "First truck",
                    "items": [ { "sale_item_id": 1, "quantity": "2000.00", "line_total": "13000.00" } ],
                    "created_by": { "id": 1, "name": "Rahim Sheikh" } } ],   // newest first
  "payments": [ { "id": 7, "amount": "10000.00", "payment_date": "2026-11-08", "method": "upi",
                  "note": "Advance", "created_by": { "id": 1, "name": "Rahim Sheikh" } } ],
  "created_by": { "id": 1, "name": "Rahim Sheikh" }, "created_at": "2026-11-08T06:30:00.000Z" }
```

### 5.6 Labours, attendance

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /labours?page&limit&search&active` | — | Paginated `Labour` |
| `POST /labours` · `PUT /labours/:id` | `{ name, phone?, address?, joining_date }` | `Labour` |
| `GET /labours/:id` | — | `Labour` |
| `PATCH /labours/:id/status` | `{ is_active, left_date? }` | `Labour` |
| `GET /attendance?date` | — | `AttendanceDay` |
| `PUT /attendance` | `{ date, records: [{ labour_id, present }] }` | `AttendanceDay` |
| `GET /labours/:id/attendance?month=2026-11` | — | `{ labour_id, month, days: [{ date, present }], summary: { present, absent } }` |

```jsonc
// Labour
{ "id": "01a1…", "name": "Kartik Mondal", "phone": "9123456780", "address": null,
  "joining_date": "2026-06-01", "left_date": null, "is_active": true, "present_today": true }

// AttendanceDay (paginated, 20 a page: labours employed on that date)
{ "date": "2026-11-08",
  "summary": { "total": 15, "present": 12, "absent": 3 },
  "items": [ { "labour_id": "01a1…", "name": "Kartik Mondal", "present": true },
             { "labour_id": "01a2…", "name": "Sujit Das", "present": false } ],
  "page": 1, "limit": 20, "total": 15, "last_page": 1 }
// PUT /attendance { "date": "2026-11-08", "records": [ { "labour_id": "01a1…", "present": true } ] }
// present → row saved (an existing row is kept); false → row removed. The app sends one switch at a time.
```

### 5.7 Expenses

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /expenses?page&limit&from&to&category&search` | — | Paginated `Expense` + `period_total` (search: note or category) |
| `POST /expenses` · `PUT /expenses/:id` | `{ category, expense_date, amount, note? }` | `Expense` (`category` is text) |
| `GET /expenses/:id` · `DELETE /expenses/:id` | — | `Expense` / `null` |
| `GET /expense-categories` | — | `string[]`: category names used before (most used first), then the defaults. For suggestions and the filter |

```jsonc
// Expense
{ "id": 40, "expense_date": "2026-11-08", "amount": "850.00", "note": "Tiffin for 15 labours",
  "category": { "id": 1, "name": "Labour Tiffin", "icon": "utensils" },
  "created_by": { "id": 1, "name": "Rahim Sheikh" } }
```

For a paginated list with an extra total, `data` is `{ items, page, limit, total, last_page, period_total }`.

### 5.8 Dashboard

```jsonc
// GET /dashboard
{ "today_sales": { "amount": "48500.00", "count": 6 },
  "total_due": "126400.00", "deliveries_today": 3,
  "present_today": 13, "labours_total": 15, "month_expenses": "18250.00",
  "month_purchases": "64200.00", "supplier_due": "21500.00",
  "recent_sales": [ /* 5 × SaleListItem */ ] }
```

`month_purchases` = Σ purchases.total from the 1st of this month to today. `supplier_due` = Σ due_amount of all purchases (§4.5). The app shows them as "This month's purchases" and "Supplier due" (tap → purchases filtered by due / partial).

### 5.9 Reports

| Endpoint | `data` |
|---|---|
| `GET /reports/sales?from&to` | `{ count, amount, by_product: [{ product_id, product_name, quantity, amount }], daily: [{ date, amount }] }` |
| `GET /reports/dues?page&limit` | Paginated `{ customer_id, name, phone, total_due, oldest_due_date }` + `grand_total` |
| `GET /reports/expenses?from&to` | `{ total, by_category: [{ name, amount, percent }] }` |
| `GET /reports/net-profit?from&to` | `{ sales, purchases, expenses, net_profit, monthly: [{ month, sales, purchases, expenses, net_profit }] }` (sales with tax; instant sales on the sale date, bookings on each delivery's date; purchases on the purchase date, §4.2) |
| `GET /reports/collections?from&to` | `{ total, by_method: [{ method, amount }], daily: [{ date, amount }] }` |
| `GET /reports/supplier-dues?page&limit` | Paginated `{ supplier_id, name, phone, total_due, oldest_due_date, purchases_count }` + `grand_total`. Only suppliers with due > 0, highest due first |

### 5.11 Suppliers, raw materials, purchases

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /suppliers?search&is_active&page&limit` | — | Paginated `Supplier` (each with `total_due`) |
| `POST /suppliers` · `PUT /suppliers/:id` | `{ name, phone?, address?, notes? }` | `Supplier` |
| `GET /suppliers/:id` | — | `Supplier` + `total_due`, `purchases_count` |
| `PATCH /suppliers/:id/status` | `{ is_active }` | `Supplier` |
| `DELETE /suppliers/:id` | — | `null` (409 if it has purchases) |
| `GET /suppliers/:id/purchases?page&limit` | — | Paginated `PurchaseListItem` |
| `GET /raw-materials?search&is_active&page&limit` | — | Paginated `RawMaterial` |
| `POST /raw-materials` · `PUT /raw-materials/:id` | `{ name, default_price? }` | `RawMaterial` |
| `PATCH /raw-materials/:id/status` | `{ is_active }` | `RawMaterial` |
| `DELETE /raw-materials/:id` | — | `null` (409 if used) |
| `GET /purchases?search&supplier_id&payment_status&from&to&page&limit` | — | Paginated `PurchaseListItem` + `summary { total, paid, due }` (search: purchase no., supplier name or phone) |
| `POST /purchases` · `PUT /purchases/:id` | see below | `Purchase` |
| `GET /purchases/:id` · `DELETE /purchases/:id` | — | `Purchase` with items and payments / `null` |
| `POST /purchases/:id/payments` | `{ amount, payment_date, method, note? }` | `Purchase` |
| `DELETE /purchases/:id/payments/:paymentId` | — | `Purchase` |

```jsonc
// POST /purchases (PUT has the same body without "payment")
{ "supplier_id": "0193…",            // or "new_supplier": { "name": "Roy Traders", "phone": "9876543210" }
  "purchase_date": "2026-12-05",
  "items": [{ "raw_material_id": "0193…", "quantity": "12", "unit_price": "1450" }],
  "transport_charge": "800", "discount": "0", "tax_percent": "0",
  "notes": "Challan 4471",
  "payment": { "amount": "10000", "method": "cash" } }   // optional first payment
```

**List order:** purchases, suppliers and raw materials are newest first (`created_at desc, id desc`, migration 0033). The supplier dues report stays highest due first.

### 5.10 Settings, app version

| Endpoint | Request body | `data` |
|---|---|---|
| `GET /settings/factory` · `PUT /settings/factory` | `{ factory_name, owner_name?, phone?, email?, address?, gst_number?, invoice_prefix? }` | `{ …fields }` |
| 🌐 `GET /app/version?platform&build` | — | `{ latest_version, latest_build, update_available, force_update, download_url, release_notes }` |
| 🌐 `GET /health` | — | `{ status: "ok", db: "ok", time }` |

---

## 6. Validation Rules (main)

| Field | Rule |
|---|---|
| phone | 10 digits, starts with 6–9. Spaces, dashes, brackets, `+91` / `91` and a leading 0 are removed first (`normalizePhone`), so the stored value is always the 10 digits |
| email | Valid email, lower-cased, trimmed |
| password | 6–64 characters |
| money fields | ≥ 0 (amounts of payments and expenses: > 0), max 2 decimals |
| quantity | > 0, max 2 decimals |
| dates | `YYYY-MM-DD`. Attendance, payments and expenses cannot be in the future |
| sale | ≥ 1 item. `discount ≤ subtotal + transport_charge` |
| purchase | ≥ 1 item (max 50). Purchase date defaults to today and cannot be in the future. `unit_price` defaults to the raw material's `default_price`. `discount ≤ subtotal + transport_charge`. Edited total ≥ paid (400). Payment ≤ due, payment date not before the purchase date and not in the future |
| names | Trimmed, 1–100 characters |
| `limit` | 1–100, default 20. `page` ≥ 1 |

## 7. Seed Data

| Seeder | Content | Environment |
|---|---|---|
| `factory_settings_seeder` | One row with defaults | all |
| `dev_sample_seeder` | 5 products, 30 customers, 80 sales, 12 labours with 2 months of attendance, prices for the 3 raw materials + Sand, 5 suppliers, 25 purchases with payments, 50 expenses | development only |

The first user is **not** seeded. It is created with `node ace user:create`.
