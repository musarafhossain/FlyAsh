# 10 · Raw Material Purchases

> **Status: Implemented** (step 18 / F20). API: migration 0032, `PurchaseService`, the endpoints in §5. App: Purchases, Suppliers and Raw materials screens, the Reports 4th card and the dashboard cards.

---

## 1. Goal

Record raw material purchases (fly ash, cement, stone dust, …) from suppliers in the same way the app records sales. A purchase can be paid in full, partly, or not at all. The rest is paid **later in one or more partial payments**. Purchases then come off the net profit.

**Like sales:** number counter, supplier picker (or a new supplier on the form), line items with price snapshots, transport, discount, tax, payments, payment status, list filters, receipt-style detail page.

**Not like sales (left out on purpose):** no bookings, no deliveries, no cancel or close, no stock tracking, and **no unit** (like products, the quantity is just a number). A purchase is always "received" on its purchase date.

---

## 2. Data Model (new tables)

All ids are UUID v7 in `CHAR(36)`, money is `DECIMAL(12,2)`, like the existing tables (05-Backend-Schema §2).

### 2.1 `suppliers`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK | | app | |
| name | VARCHAR(150) | no | | |
| phone | VARCHAR(15) | yes | NULL | Unique when present |
| address | VARCHAR(500) | yes | NULL | |
| notes | TEXT | yes | NULL | |
| is_active | TINYINT(1) | no | 1 | Inactive suppliers are hidden from the picker |
| created_by | CHAR(36) FK → users.id | yes | NULL | |
| created_at / updated_at | DATETIME | no | | |

Supplier due is **not stored**. It is calculated from purchases (§4.2).

### 2.2 `raw_materials`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK | | app | |
| name | VARCHAR(100) | no | | Unique (e.g. Fly Ash, Cement, Stone Dust) |
| default_price | DECIMAL(12,2) | no | 0.00 | Pre-filled on the purchase form, can be changed per line |
| is_active | TINYINT(1) | no | 1 | |
| created_at / updated_at | DATETIME | no | | |

### 2.3 `purchases`

| Column | Type | Null | Default | Notes |
|---|---|---|---|---|
| id | CHAR(36) PK | | app | |
| purchase_no | VARCHAR(20) | no | | Unique, e.g. `PUR-000001` |
| supplier_id | CHAR(36) FK → suppliers.id | no | | |
| purchase_date | DATE | no | | Business date (factory's today by default) |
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

**Indexes:** `(purchase_date)`, `(supplier_id, purchase_date)`, `(payment_status)`.

### 2.4 `purchase_items`

| Column | Type | Null | Notes |
|---|---|---|---|
| id | CHAR(36) PK | | |
| purchase_id | CHAR(36) FK → purchases.id (cascade) | no | |
| raw_material_id | CHAR(36) FK → raw_materials.id | no | |
| raw_material_name | VARCHAR(100) | no | Snapshot |
| quantity | DECIMAL(12,2) | no | > 0 |
| unit_price | DECIMAL(12,2) | no | ≥ 0 |
| line_total | DECIMAL(12,2) | no | quantity × unit_price |

### 2.5 `purchase_payments`

| Column | Type | Null | Notes |
|---|---|---|---|
| id | CHAR(36) PK | | |
| purchase_id | CHAR(36) FK → purchases.id (cascade) | no | |
| amount | DECIMAL(12,2) | no | > 0, not more than the current due |
| payment_date | DATE | no | Not before the purchase date, not in the future |
| method | ENUM('cash','upi','bank','other') | no | Same as sale payments |
| note | VARCHAR(255) | yes | |
| created_by | CHAR(36) FK → users.id | yes | |
| created_at / updated_at | DATETIME | no | |

### 2.6 `factory_settings` (new columns)

| Column | Type | Default | Notes |
|---|---|---|---|
| purchase_prefix | VARCHAR(10) | 'PUR-' | Editable in Settings → Factory profile |
| last_purchase_no | INT UNSIGNED | 0 | Locked `FOR UPDATE` and +1 inside the purchase transaction (same as `last_invoice_no`) |

---

## 3. Rules

- **Create:** supplier (existing `supplier_id` or `new_supplier { name, phone? }` created in the same transaction), date, at least 1 item, optional transport / discount / tax, optional **initial payment** `{ amount, method, note? }`.
- **Edit:** items, charges, date and notes can be changed. The new total must not be less than the amount already paid (422).
- **Payments:** add a payment any time while `due_amount > 0`; delete a payment (totals recalculated). This is the "partial, later payment" flow.
- **Delete purchase:** soft delete; its payments stop counting everywhere.
- **Supplier delete:** only when the supplier has no purchases (otherwise deactivate). **Raw material delete:** only when no purchase item uses it.
- Every write runs in one transaction and ends with `PurchaseService.recalculate()`.

---

## 4. Calculations

### 4.1 `PurchaseService.recalculate(purchase)`

```
for each item: line_total = quantity × unit_price
subtotal       = Σ line_total
taxable        = subtotal + transport_charge − discount        (reject if < 0)
tax_amount     = round(taxable × tax_percent / 100, 2)
total          = taxable + tax_amount
paid_amount    = Σ purchase_payments.amount                     (reject if > total)
due_amount     = total − paid_amount
payment_status = paid_amount = 0 ? 'due' : (due_amount = 0 ? 'paid' : 'partial')
```

Same formula as `SaleService.recalculate` (05-Backend-Schema §4.1).

### 4.2 Supplier due

```
supplier_due   = Σ purchases.due_amount WHERE supplier_id = :id AND deleted_at IS NULL
total_supplier_due = Σ purchases.due_amount WHERE deleted_at IS NULL
```

### 4.3 Net profit (changed)

```
sales        = (unchanged, 05-Backend-Schema §4.2)
purchases    = Σ purchases.total WHERE deleted_at IS NULL AND purchase_date BETWEEN from AND to
expenses     = Σ expenses.amount WHERE expense_date BETWEEN from AND to
net_profit   = sales − purchases − expenses
```

Purchases count on the **purchase date** at their full total (paid or not), the same way sales count on the delivered date and not on the payment date.

> **Double counting:** today raw materials are recorded as expenses (categories Fly Ash, Cement, Stone Dust). When purchases go live, those categories are deactivated for new entries and raw materials are recorded only as purchases. Old expense rows stay as they are, so past months do not change.

---

## 5. API (all 🔒)

| Method | Path | Purpose |
|---|---|---|
| GET | `/suppliers?search&is_active&page&limit` | List with `total_due` per supplier |
| POST | `/suppliers` | Create |
| GET | `/suppliers/:id` | Detail + `total_due`, `purchases_count` |
| PUT | `/suppliers/:id` | Edit |
| PATCH | `/suppliers/:id/status` | Activate / deactivate |
| DELETE | `/suppliers/:id` | Only without purchases (409 otherwise) |
| GET | `/suppliers/:id/purchases?page&limit` | Purchases of one supplier |
| GET | `/raw-materials?search&is_active&page&limit` | List |
| POST | `/raw-materials` | Create |
| PUT | `/raw-materials/:id` | Edit |
| PATCH | `/raw-materials/:id/status` | Activate / deactivate |
| DELETE | `/raw-materials/:id` | Only when unused (409 otherwise) |
| GET | `/purchases?search&supplier_id&payment_status&from&to&page&limit` | List (search = purchase no. / supplier name / phone); `summary { total, paid, due }` for the filter |
| POST | `/purchases` | Create (with optional initial payment) |
| GET | `/purchases/:id` | Detail with items and payments |
| PUT | `/purchases/:id` | Edit |
| DELETE | `/purchases/:id` | Soft delete |
| POST | `/purchases/:id/payments` | Add a (partial) payment |
| DELETE | `/purchases/:id/payments/:paymentId` | Remove a payment |
| GET | `/reports/supplier-dues` *(optional)* | Suppliers with due > 0, highest first |

Same envelope, pagination, money-as-string and error codes as the rest of the API (07-API-Reference §1).

**Example create body:**

```json
{
  "supplier_id": "0193…",
  "purchase_date": "2026-12-05",
  "items": [{ "raw_material_id": "0193…", "quantity": "12", "unit_price": "1450" }],
  "transport_charge": "800",
  "discount": "0",
  "tax_percent": "0",
  "notes": "Challan 4471",
  "payment": { "amount": "10000", "method": "cash" }
}
```

---

## 6. Reports & Dashboard (changes)

### 6.1 `GET /reports/net-profit`

```jsonc
{
  "sales": "250000.00",
  "purchases": "120000.00",   // new
  "expenses": "40000.00",
  "net_profit": "90000.00",   // sales − purchases − expenses
  "monthly": [{ "month": "2026-12", "sales": "…", "purchases": "…", "expenses": "…", "net_profit": "…" }]
}
```

**App (Reports screen):** 4 stat cards: Sales · Purchases · Expenses · Net profit. Each month card gets a Purchases line. The chart shows purchases as a third bar (or stacked with expenses). PDF and Excel exports get a Purchases column.

### 6.2 `GET /dashboard`

New fields:

```jsonc
{
  "month_purchases": "120000.00",  // Σ purchases.total from the 1st of the month to today
  "supplier_due": "35000.00"       // Σ purchases.due_amount (what the factory owes)
}
```

**App (Dashboard):** two new cards: "This month's purchases" and "Supplier due" (tap → purchases filtered by due/partial).

---

## 7. App (Flutter)

- **Drawer:** Purchases · Suppliers · Raw materials (after Expenses).
- **Routes:** `/purchases`, `/purchases/new`, `/purchases/:id`, `/purchases/:id/edit`, `/suppliers`, `/suppliers/new`, `/suppliers/:id`, `/suppliers/:id/edit`, `/raw-materials`, `/raw-materials/new`, `/raw-materials/:id/edit`.
- **Purchase list:** search, filter chips (payment status), date range, supplier filter; summary bar (total / paid / due); reuses `PagedList`, `DataTableCard`, status pill.
- **Purchase form:** supplier picker (`showSearchPicker`) or new supplier, date (`DateField`), items (raw material picker, quantity, price pre-filled from `default_price`), transport / discount / tax, live totals with `Decimal`, optional initial payment.
- **Purchase detail:** header with status, items, totals, **Payments** section with "Add payment" (amount defaults to the due) and delete, edit and delete actions.
- **Supplier detail:** contact (call / WhatsApp), total due, purchase list.
- **Cache:** any purchase or payment change reloads the purchase list, supplier, dashboard and reports.
- **Strings:** every label in `app_en.arb` and `app_bn.arb`.

---

## 8. Implementation Order (all done)

1. Migrations + models (`suppliers`, `raw_materials`, `purchases`, `purchase_items`, `purchase_payments`, `factory_settings` columns); seed the 3 raw materials.
2. `PurchaseService` + controllers + validators + Japa tests (recalculate, partial payments, overpay 422, edit below paid 422, deletes 409, number counter).
3. Reports and dashboard changes + tests (net profit with purchases).
4. Expense categories are free text, so there are no Fly Ash / Cement / Stone Dust categories to deactivate; record these as purchases.
5. Flutter: data layer, screens, dashboard / reports changes, widget tests, Bengali strings.
6. Update docs 01–08 (remove the "Planned" notes, add the real sections) and the API version (1.9).

**Done when:** a purchase can be created with a part payment, later paid off in two more payments, shows in supplier due and on the dashboard, and the net profit for that month goes down by its total.
