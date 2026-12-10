# 07 · API Reference: FlyAsh

| | |
|---|---|
| **Document** | Complete REST API reference (every endpoint, payload and response case) |
| **Version** | 1.10 (supplier, raw material and purchase API moved in from the old purchases plan doc; suppliers, raw materials and purchases with partial payments; purchases in net profit and dashboard; labours and attendance are non-financial; no wage fields, wage endpoints or wage payments; UUID ids; products without unit / cost; sales tax; optional customer phone; free-text expense category) |
| **Date** | 2026-11-29 |
| **Source** | Every response below was captured from the running API (`backend/`); long lists are shortened to 2 items. The purchase examples in §13 are built from the models and validators |
| **Related docs** | 02-TRD §4 (API standards) · 05-Backend-Schema (tables, calculations) |

---

## 1. Basics

| Item | Value |
|---|---|
| Base URL | `http://localhost:3333/api/v1` (dev, Android emulator: `http://10.0.2.2:3333/api/v1`) · `https://flyash.musaraf.org.in/api/v1` (production) |
| Format | JSON request and response bodies, `Content-Type: application/json` |
| Auth | `Authorization: Bearer <token>` on every endpoint except those marked 🌐 |
| Language | `Accept-Language: en` (default) or `bn` (Bengali) on every request. See §1.6 |
| Keys | `snake_case` |
| Money | String with 2 decimals in responses (`"1500.00"`). Requests accept a number or a numeric string (`1500`, `"1500.50"`) |
| Business dates | `YYYY-MM-DD` (months `YYYY-MM`), no timezone. Show as is. See §1.7 |
| Timestamps | ISO-8601 in UTC (`2026-11-08T06:30:00.000Z`). Show in the device timezone. See §1.7 |
| Factory date headers | Every response: `X-Business-Date: 2026-11-08`, `X-Business-Timezone: Asia/Kolkata` |
| Booleans in query strings | `true` / `false` (also `1` / `0`) |
| Phone numbers | Stored and returned as 10 digits. Requests may send `+91 98765-43210`, `919876543210` or `098765 43210`: spaces, dashes, brackets, the country code and a leading 0 are removed before validation. The same applies to `login` in `POST /auth/login` when it has no `@` |
| IDs | UUID v7 strings (`"019a6b2c-1001-7001-8001-000000000001"`). A `:id` that is not a UUID returns `404 Route not found` |

### 1.1 Response envelope

Every response, success or error, has the same 4 keys:

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer fetched successfully",
  "data": {}
}
```

| Case | `data` |
|---|---|
| Single record | The object |
| Paginated list | `{ items, page, limit, total, last_page }` (+ extra keys on some lists, e.g. `period_total`, `totals`) |
| Action without a result (delete, logout) | `null` |
| Validation error (`422`) | `{ errors: [{ field, message }] }` (+ `existing_customer_id` for duplicate customer phones) |
| Other errors | `null` (or a small object, e.g. `{ tries_left }`) |

### 1.2 Pagination

List endpoints accept `page` (default `1`) and `limit` (default `20`, max `100`):

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customers fetched successfully",
  "data": {
    "items": [
      "…"
    ],
    "page": 1,
    "limit": 20,
    "total": 134,
    "last_page": 7
  }
}
```

The app loads the next page while `page < last_page`.

### 1.3 Status codes

| Code | Meaning | `message` example |
|---|---|---|
| `200` | OK | `Sale fetched successfully` |
| `201` | Created | `Customer created successfully` |
| `400` | Business rule failed (show `message` to the user) | `Only a booked sale can be cancelled` |
| `401` | Missing/invalid token, or deactivated user → clear token, go to Login | `Unauthorized` · `Your account is deactivated` |
| `404` | Record or route not found | `Record not found` · `Route not found` |
| `409` | Conflict (record in use) | `Product is used in sales. Deactivate it instead` |
| `422` | Validation failed (show each error under its field) | `Validation failed` |
| `429` | Too many attempts (login, OTP) | `Too many attempts. Try again in 15 minute(s)` |
| `500` | Unexpected server error | `Something went wrong. Please try again` |

### 1.4 Common error responses

These apply to **every** authenticated endpoint and are not repeated below:

**401 · No token / invalid token**

```json
{
  "success": false,
  "status_code": 401,
  "message": "Unauthorized",
  "data": null
}
```

**404 · Record not found (any `:id`)**

```json
{
  "success": false,
  "status_code": 404,
  "message": "Record not found",
  "data": null
}
```

**404 · Unknown route**

```json
{
  "success": false,
  "status_code": 404,
  "message": "Route not found",
  "data": null
}
```

**500 · Server error** (in development the real error message is shown)

```json
{
  "success": false,
  "status_code": 500,
  "message": "Something went wrong. Please try again",
  "data": null
}
```

### 1.5 Rate limits

| Endpoint | Limit |
|---|---|
| `POST /auth/login` | 5 **failed** attempts per 15 min per IP + login, then blocked for 15 min |
| `POST /auth/forgot-password` | 3 requests per 15 min per IP + email |
| `POST /auth/verify-otp`, `POST /auth/reset-password` | 10 requests per 15 min per IP |

### 1.6 Localization (English / Bengali)

Send `Accept-Language: bn` to get every `message` (success, business errors, validation errors and field names) in Bengali, or `en` for English. Without the header, authenticated requests use the saved user language (`users.locale`, see `PUT /auth/preferences`) and public requests use English. Any other language falls back to English. The response has a `Content-Language: en|bn` header. Only the text changes: keys, `field` names in `errors`, numbers and amounts stay the same (Latin digits).

The examples in this document are in English. Bengali examples:

**400 · Wrong password**: `POST /api/v1/auth/login` with `Accept-Language: bn`

```json
{
  "success": false,
  "status_code": 400,
  "message": "ফোন/ইমেইল অথবা পাসওয়ার্ড ভুল",
  "data": null
}
```

**422 · Validation errors**: `POST /api/v1/users` with `Accept-Language: bn`

```json
{
  "success": false,
  "status_code": 422,
  "message": "তথ্যে ভুল আছে",
  "data": {
    "errors": [
      {
        "field": "phone",
        "message": "ফোন নম্বর সঠিক ফরম্যাটে নেই"
      },
      {
        "field": "password",
        "message": "পাসওয়ার্ড কমপক্ষে 6 অক্ষরের হতে হবে"
      }
    ]
  }
}
```

**400 · Business rule**: `POST /api/v1/sales` with `Accept-Language: bn`

```json
{
  "success": false,
  "status_code": 400,
  "message": "পেমেন্ট (₹1000.00) মোট দামের (₹65.00) বেশি হতে পারবে না",
  "data": null
}
```

**200 · Success (shortened)**: `GET /api/v1/products?limit=1` with `Accept-Language: bn`

```json
{
  "success": true,
  "status_code": 200,
  "message": "প্রোডাক্টের তালিকা পাওয়া গেছে",
  "data": {
    "items": [
      {
        "id": "019a6b2c-1002-7002-8002-000000000002",
        "name": "Fly Ash Brick 9×4×2.5",
        "default_price": "5.80",
        "notes": null,
        "is_active": true,
        "created_at": "2026-11-08T14:18:10.000Z",
        "updated_at": "2026-11-08T14:18:10.000Z"
      }
    ],
    "page": 1,
    "limit": 1,
    "total": 5,
    "last_page": 5
  }
}
```

### 1.7 Dates and time

| Kind | Fields | Format | How the app shows it |
|---|---|---|---|
| **Timestamp** (when it happened) | `created_at`, `updated_at`, `last_login_at`, `cancelled_at` | `2026-11-08T14:22:18.000Z` (UTC) | Convert to the **device** timezone (`toLocal()`) |
| **Business date** (which day it counts for) | `sale_date`, `delivered_date`, `payment_date`, `date`, `expense_date`, `joining_date`, `left_date` | `2026-11-08` | Show **as is**. Never convert to another timezone |

- **Today = the factory day** (`Asia/Kolkata`), which changes at midnight IST. All "today" defaults on the server (sale date, payment date, attendance date, expense date, report ranges) and all "cannot be a future date" checks use it.
- **Every response** has `X-Business-Date` (the factory date) and `X-Business-Timezone`. Use `X-Business-Date` as the app default "today" instead of the device clock, so a phone in another timezone never sends a date the server rejects as future.
- **Reports and the dashboard are based on business dates**, so the numbers are the same for every viewer in every timezone.

```http
HTTP/1.1 200 OK
Content-Type: application/json; charset=utf-8
Content-Language: en
X-Business-Date: 2026-11-08
X-Business-Timezone: Asia/Kolkata
```

---

## 2. Endpoint index

| # | Method | Path | Auth | Purpose |
|---|---|---|---|---|
| 1 | `GET` | [`/health`](#get-health) | 🌐 | Health check |
| 2 | `GET` | [`/app/version`](#get-appversion) | 🌐 | Check for an app update |
| 3 | `POST` | [`/auth/login`](#post-authlogin) | 🌐 | Login |
| 4 | `POST` | [`/auth/logout`](#post-authlogout) | 🔒 | Logout |
| 5 | `GET` | [`/auth/me`](#get-authme) | 🔒 | My profile |
| 6 | `PUT` | [`/auth/me`](#put-authme) | 🔒 | Edit my profile |
| 7 | `PUT` | [`/auth/password`](#put-authpassword) | 🔒 | Change my password |
| 8 | `PUT` | [`/auth/preferences`](#put-authpreferences) | 🔒 | Save my language and theme |
| 9 | `POST` | [`/auth/forgot-password`](#post-authforgot-password) | 🌐 | ① Send OTP |
| 10 | `POST` | [`/auth/verify-otp`](#post-authverify-otp) | 🌐 | ② Verify OTP |
| 11 | `POST` | [`/auth/reset-password`](#post-authreset-password) | 🌐 | ③ Set new password |
| 12 | `GET` | [`/users`](#get-users) | 🔒 | List users |
| 13 | `POST` | [`/users`](#post-users) | 🔒 | Add a user |
| 14 | `GET` | [`/users/:id`](#get-usersid) | 🔒 | Get a user |
| 15 | `PUT` | [`/users/:id`](#put-usersid) | 🔒 | Edit a user |
| 16 | `PATCH` | [`/users/:id/status`](#patch-usersidstatus) | 🔒 | Activate / deactivate a user |
| 17 | `PUT` | [`/users/:id/password`](#put-usersidpassword) | 🔒 | Reset a user's password |
| 18 | `GET` | [`/products`](#get-products) | 🔒 | List products |
| 19 | `POST` | [`/products`](#post-products) | 🔒 | Add a product |
| 20 | `GET` | [`/products/:id`](#get-productsid) | 🔒 | Get a product |
| 21 | `PUT` | [`/products/:id`](#put-productsid) | 🔒 | Edit a product |
| 22 | `PATCH` | [`/products/:id/status`](#patch-productsidstatus) | 🔒 | Activate / deactivate |
| 23 | `DELETE` | [`/products/:id`](#delete-productsid) | 🔒 | Delete a product |
| 24 | `GET` | [`/customers`](#get-customers) | 🔒 | List customers |
| 25 | `POST` | [`/customers`](#post-customers) | 🔒 | Add a customer |
| 26 | `GET` | [`/customers/:id`](#get-customersid) | 🔒 | Get a customer |
| 27 | `PUT` | [`/customers/:id`](#put-customersid) | 🔒 | Edit a customer |
| 28 | `PATCH` | [`/customers/:id/status`](#patch-customersidstatus) | 🔒 | Activate / deactivate |
| 29 | `DELETE` | [`/customers/:id`](#delete-customersid) | 🔒 | Delete a customer |
| 30 | `GET` | [`/customers/:id/sales`](#get-customersidsales) | 🔒 | A customer's sales |
| 31 | `GET` | [`/sales`](#get-sales) | 🔒 | List sales |
| 32 | `POST` | [`/sales`](#post-sales) | 🔒 | Create a sale or booking |
| 33 | `GET` | [`/sales/:id`](#get-salesid) | 🔒 | Get a sale |
| 34 | `PUT` | [`/sales/:id`](#put-salesid) | 🔒 | Edit a sale |
| 35 | `DELETE` | [`/sales/:id`](#delete-salesid) | 🔒 | Delete a sale |
| 36 | `POST` | [`/sales/:id/deliver`](#post-salesiddeliver) | 🔒 | Deliver everything left of a booking |
| 37 | `POST` | [`/sales/:id/deliveries`](#post-salesiddeliveries) | 🔒 | Add a (partial) delivery |
| 38 | `DELETE` | [`/sales/:id/deliveries/:deliveryId`](#delete-salesiddeliveriesdeliveryid) | 🔒 | Remove a delivery |
| 39 | `POST` | [`/sales/:id/close`](#post-salesidclose) | 🔒 | Close a booking at what was delivered |
| 40 | `POST` | [`/sales/:id/cancel`](#post-salesidcancel) | 🔒 | Cancel a booking |
| 41 | `POST` | [`/sales/:id/payments`](#post-salesidpayments) | 🔒 | Add a payment |
| 42 | `DELETE` | [`/sales/:id/payments/:paymentId`](#delete-salesidpaymentspaymentid) | 🔒 | Remove a payment |
| 43 | `GET` | [`/labours`](#get-labours) | 🔒 | List labours |
| 44 | `POST` | [`/labours`](#post-labours) | 🔒 | Add a labour |
| 45 | `GET` | [`/labours/:id`](#get-laboursid) | 🔒 | Get a labour |
| 46 | `PUT` | [`/labours/:id`](#put-laboursid) | 🔒 | Edit a labour |
| 47 | `PATCH` | [`/labours/:id/status`](#patch-laboursidstatus) | 🔒 | Activate / deactivate |
| 48 | `GET` | [`/attendance`](#get-attendance) | 🔒 | Attendance for a day |
| 49 | `PUT` | [`/attendance`](#put-attendance) | 🔒 | Save attendance |
| 50 | `GET` | [`/labours/:id/attendance`](#get-laboursidattendance) | 🔒 | A labour's month calendar |
| 51 | `GET` | [`/expenses`](#get-expenses) | 🔒 | List expenses |
| 52 | `POST` | [`/expenses`](#post-expenses) | 🔒 | Add an expense |
| 53 | `GET` | [`/expenses/:id`](#get-expensesid) | 🔒 | Get an expense |
| 54 | `PUT` | [`/expenses/:id`](#put-expensesid) | 🔒 | Edit an expense |
| 55 | `DELETE` | [`/expenses/:id`](#delete-expensesid) | 🔒 | Delete an expense |
| 56 | `GET` | [`/expense-categories`](#get-expense-categories) | 🔒 | Category suggestions |
| 57 | `GET` | [`/suppliers`](#get-suppliers) | 🔒 | List suppliers |
| 58 | `POST` | [`/suppliers`](#post-suppliers) | 🔒 | Add a supplier |
| 59 | `GET` | [`/suppliers/:id`](#get-suppliersid) | 🔒 | Get a supplier |
| 60 | `PUT` | [`/suppliers/:id`](#put-suppliersid) | 🔒 | Edit a supplier |
| 61 | `PATCH` | [`/suppliers/:id/status`](#patch-suppliersidstatus) | 🔒 | Activate / deactivate |
| 62 | `DELETE` | [`/suppliers/:id`](#delete-suppliersid) | 🔒 | Delete a supplier |
| 63 | `GET` | [`/suppliers/:id/purchases`](#get-suppliersidpurchases) | 🔒 | A supplier's purchases |
| 64 | `GET` | [`/raw-materials`](#get-raw-materials) | 🔒 | List raw materials |
| 65 | `POST` | [`/raw-materials`](#post-raw-materials) | 🔒 | Add a raw material |
| 66 | `GET` | [`/raw-materials/:id`](#get-raw-materialsid) | 🔒 | Get a raw material |
| 67 | `PUT` | [`/raw-materials/:id`](#put-raw-materialsid) | 🔒 | Edit a raw material |
| 68 | `PATCH` | [`/raw-materials/:id/status`](#patch-raw-materialsidstatus) | 🔒 | Activate / deactivate |
| 69 | `DELETE` | [`/raw-materials/:id`](#delete-raw-materialsid) | 🔒 | Delete a raw material |
| 70 | `GET` | [`/purchases`](#get-purchases) | 🔒 | List purchases |
| 71 | `POST` | [`/purchases`](#post-purchases) | 🔒 | Save a purchase |
| 72 | `GET` | [`/purchases/:id`](#get-purchasesid) | 🔒 | Get a purchase |
| 73 | `PUT` | [`/purchases/:id`](#put-purchasesid) | 🔒 | Edit a purchase |
| 74 | `DELETE` | [`/purchases/:id`](#delete-purchasesid) | 🔒 | Delete a purchase |
| 75 | `POST` | [`/purchases/:id/payments`](#post-purchasesidpayments) | 🔒 | Add a payment |
| 76 | `DELETE` | [`/purchases/:id/payments/:paymentId`](#delete-purchasesidpaymentspaymentid) | 🔒 | Remove a payment |
| 77 | `GET` | [`/dashboard`](#get-dashboard) | 🔒 | Dashboard |
| 78 | `GET` | [`/reports/sales`](#get-reportssales) | 🔒 | Sales report |
| 79 | `GET` | [`/reports/dues`](#get-reportsdues) | 🔒 | Dues report |
| 80 | `GET` | [`/reports/expenses`](#get-reportsexpenses) | 🔒 | Expense report |
| 81 | `GET` | [`/reports/net-profit`](#get-reportsnet-profit) | 🔒 | Net profit report |
| 82 | `GET` | [`/reports/collections`](#get-reportscollections) | 🔒 | Collection report |
| 83 | `GET` | [`/reports/supplier-dues`](#get-reportssupplier-dues) | 🔒 | Supplier dues report |
| 84 | `GET` | [`/settings/factory`](#get-settingsfactory) | 🔒 | Factory profile |
| 85 | `PUT` | [`/settings/factory`](#put-settingsfactory) | 🔒 | Edit factory profile |

**85 endpoints.** 🔒 = needs a Bearer token · 🌐 = public

---

## 3. Health & App version

Public endpoints (no token).

### GET /health

**Health check** · 🌐 Public

Returns `200` when the API and the database are reachable.

**Responses**

✅ **200 OK** · Healthy

```json
{
  "success": true,
  "status_code": 200,
  "message": "Healthy",
  "data": {
    "status": "ok",
    "db": "ok",
    "time": "2026-11-08T14:55:47.920Z"
  }
}
```

---

### GET /app/version

**Check for an app update** · 🌐 Public

Called on app launch and from Settings → About. `force_update` is `true` when the installed build is older than the minimum supported build.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `platform` | enum | yes | `android` · `windows` · `web` |
| `build` | integer | no | Installed build number (the `+N` in pubspec). Omit to just read the latest |

**Example request**

```http
GET /api/v1/app/version?platform=android&build=1
```

**Responses**

✅ **200 OK** · No release published yet

```json
{
  "success": true,
  "status_code": 200,
  "message": "No release published yet",
  "data": {
    "latest_version": null,
    "latest_build": null,
    "update_available": false,
    "force_update": false,
    "download_url": null,
    "release_notes": null
  }
}
```

❌ **422 Validation failed** · Invalid platform

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "platform",
        "message": "The selected platform is invalid"
      }
    ]
  }
}
```

✅ **200 · Update available (example once a release is published)**

```json
{
  "success": true,
  "status_code": 200,
  "message": "Version info fetched",
  "data": {
    "latest_version": "1.2.0",
    "latest_build": 12,
    "update_available": true,
    "force_update": false,
    "download_url": "https://api.example.com/downloads/flyash-1.2.0.apk",
    "release_notes": "Sales report export added"
  }
}
```

---

## 4. Auth

Login returns an opaque token with **no expiry**. Send it as `Authorization: Bearer <token>`. It is revoked on logout, deactivation, or a password change/reset.

### POST /auth/login

**Login** · 🌐 Public

Log in with phone **or** email. 5 failed attempts per 15 minutes (per IP + login) block further tries with `429`.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `login` | string | yes | Phone or email. Without `@` it is a phone: `9876543210`, `+919876543210`, `919876543210`, `+91 98765-43210` or `09876543210` all log in the same user |
| `password` | string | yes | — |
| `device_name` | string | no | Shown as the token name, e.g. "Android" |

**Example request**

```http
POST /api/v1/auth/login
Content-Type: application/json

{
  "login": "9876543210",
  "password": "secret123",
  "device_name": "Android"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Login successful",
  "data": {
    "token": "oat_MTI.ZE9BM3J5azhpVDJ6RHRKOUVyeEpBaVdOVzhMUTZiZWswMzJNTnowNTE0MjYwMTg1ODQ",
    "user": {
      "id": "019a6b2c-1001-7001-8001-000000000001",
      "name": "Test Owner",
      "phone": "9876543210",
      "email": "owner@test.com",
      "locale": "en",
      "theme_mode": "system",
      "accent_color": "blue",
      "is_active": true,
      "last_login_at": "2026-11-08T14:55:46.446Z",
      "created_at": "2026-11-08T14:18:17.000Z",
      "updated_at": "2026-11-08T14:55:46.447Z"
    }
  }
}
```

❌ **400 Bad Request** · Wrong phone/email or password

<details><summary>Request body</summary>

```json
{
  "login": "9876543210",
  "password": "wrong"
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Invalid phone/email or password",
  "data": null
}
```

❌ **422 Validation failed** · Missing fields

<details><summary>Request body</summary>

```json
{}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "login",
        "message": "The phone or email field is required"
      },
      {
        "field": "password",
        "message": "The password field is required"
      }
    ]
  }
}
```

❌ **429 · Too many failed attempts**

```json
{
  "success": false,
  "status_code": 429,
  "message": "Too many attempts. Try again in 15 minute(s)",
  "data": null
}
```

---

### POST /auth/logout

**Logout** · 🔒 Bearer token

Revokes the current token only (other devices stay logged in).

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Logged out successfully",
  "data": null
}
```

❌ **401 Unauthorized** · Using the token after logout

```json
{
  "success": false,
  "status_code": 401,
  "message": "Unauthorized",
  "data": null
}
```

---

### GET /auth/me

**My profile** · 🔒 Bearer token

> A deactivated user gets `401` with message `Your account is deactivated`.

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Profile fetched successfully",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "name": "Test Owner",
    "phone": "9876543210",
    "email": "owner@test.com",
    "locale": "en",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": "2026-11-08T14:55:46.000Z",
    "created_at": "2026-11-08T14:18:17.000Z",
    "updated_at": "2026-11-08T14:55:46.000Z"
  }
}
```

❌ **401 Unauthorized** · No token

```json
{
  "success": false,
  "status_code": 401,
  "message": "Unauthorized",
  "data": null
}
```

❌ **401 Unauthorized** · Invalid token

```json
{
  "success": false,
  "status_code": 401,
  "message": "Unauthorized",
  "data": null
}
```

---

### PUT /auth/me

**Edit my profile** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars |
| `phone` | string | yes | 10 digits, starts with 6–9, unique |
| `email` | string \| null | no | Valid email, unique. `null` clears it |

**Example request**

```http
PUT /api/v1/auth/me
Content-Type: application/json

{
  "name": "Test Owner",
  "phone": "9876543210",
  "email": "owner@test.com"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Profile updated successfully",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "name": "Test Owner",
    "phone": "9876543210",
    "email": "owner@test.com",
    "locale": "en",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": "2026-11-08T14:55:46.000Z",
    "created_at": "2026-11-08T14:18:17.000Z",
    "updated_at": "2026-11-08T14:55:46.000Z"
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "name": "",
  "phone": "12345",
  "email": "not-an-email"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "name",
        "message": "The name field is required"
      },
      {
        "field": "phone",
        "message": "The phone field format is invalid"
      },
      {
        "field": "email",
        "message": "The email field must be a valid email address"
      }
    ]
  }
}
```

---

### PUT /auth/password

**Change my password** · 🔒 Bearer token

Logs out all **other** devices; the current device stays logged in.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `current_password` | string | yes | — |
| `password` | string | yes | 6–64 chars |
| `password_confirmation` | string | yes | Must equal `password` |

**Example request**

```http
PUT /api/v1/auth/password
Content-Type: application/json

{
  "current_password": "secret123",
  "password": "secret123",
  "password_confirmation": "secret123"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Password changed. Other devices were logged out",
  "data": null
}
```

❌ **422 Validation failed** · Wrong current password

<details><summary>Request body</summary>

```json
{
  "current_password": "nope",
  "password": "secret123",
  "password_confirmation": "secret123"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "current_password",
        "message": "Current password is incorrect"
      }
    ]
  }
}
```

❌ **422 Validation failed** · Confirmation does not match

<details><summary>Request body</summary>

```json
{
  "current_password": "secret123",
  "password": "abcdef",
  "password_confirmation": "abcdeg"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "password_confirmation",
        "message": "The password and password confirmation fields must match"
      }
    ]
  }
}
```

---

### PUT /auth/preferences

**Save my language and theme** · 🔒 Bearer token

Saves the language and appearance to the account (`users.locale`, `users.theme_mode`, `users.accent_color`), so they follow the user to every device. Only the fields sent are changed. The locale is also used for emails and for API messages when a request has no `Accept-Language` header; when `locale` changes, the response is already in the new language.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `locale` | enum | no | `en` · `bn` |
| `theme_mode` | enum | no | `system` · `light` · `dark` |
| `accent_color` | enum | no | `brick` (default for new users) · `blue` · `emerald` · `violet` · `slate` |

**Example request**

```http
PUT /api/v1/auth/preferences
Content-Type: application/json

{
  "theme_mode": "dark",
  "accent_color": "emerald"
}
```

**Responses**

✅ **200 OK** · Theme mode and color saved

```json
{
  "success": true,
  "status_code": 200,
  "message": "Preferences saved",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "name": "Test Owner",
    "phone": "9876543210",
    "email": "owner@test.com",
    "locale": "en",
    "theme_mode": "dark",
    "accent_color": "emerald",
    "is_active": true,
    "last_login_at": "2026-11-08T14:55:46.000Z",
    "created_at": "2026-11-08T14:18:17.000Z",
    "updated_at": "2026-11-08T14:55:46.537Z"
  }
}
```

✅ **200 OK** · Language saved (answer in Bengali)

```json
{
  "success": true,
  "status_code": 200,
  "message": "পছন্দ সেভ হয়েছে",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "name": "Test Owner",
    "phone": "9876543210",
    "email": "owner@test.com",
    "locale": "bn",
    "theme_mode": "dark",
    "accent_color": "emerald",
    "is_active": true,
    "last_login_at": "2026-11-08T14:55:46.000Z",
    "created_at": "2026-11-08T14:18:17.000Z",
    "updated_at": "2026-11-08T14:55:46.543Z"
  }
}
```

❌ **422 Validation failed** · Invalid values

<details><summary>Request body</summary>

```json
{
  "locale": "fr",
  "theme_mode": "blue",
  "accent_color": "pink"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "locale",
        "message": "The selected language is invalid"
      },
      {
        "field": "theme_mode",
        "message": "The selected theme mode is invalid"
      },
      {
        "field": "accent_color",
        "message": "The selected theme color is invalid"
      }
    ]
  }
}
```

---

## 5. Forgot password (email OTP)

3 steps, 3 screens: **send OTP → verify OTP (get `reset_token`) → set new password**. The OTP is valid for 10 minutes and 5 tries; the `reset_token` is signed, valid for 10 minutes and single use. In development the OTP is printed in the API console.

### POST /auth/forgot-password

**① Send OTP** · 🌐 Public

Always returns the same `200` message (even for unknown emails). Limit: 3 requests per 15 minutes per IP + email.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `email` | string | yes | Valid email |

**Example request**

```http
POST /api/v1/auth/forgot-password
Content-Type: application/json

{
  "email": "owner@test.com"
}
```

**Responses**

✅ **200 OK** · Success (same for unknown emails)

```json
{
  "success": true,
  "status_code": 200,
  "message": "If this email is registered, an OTP has been sent",
  "data": null
}
```

❌ **422 Validation failed** · Invalid email

<details><summary>Request body</summary>

```json
{
  "email": "bad"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "email",
        "message": "The email field must be a valid email address"
      }
    ]
  }
}
```

---

### POST /auth/verify-otp

**② Verify OTP** · 🌐 Public

Returns a `reset_token` for step ③. After 5 wrong OTPs the OTP is deleted and a new one must be requested. Limit: 10 requests per 15 minutes per IP.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `email` | string | yes | — |
| `otp` | string | yes | Exactly 6 digits |

**Example request**

```http
POST /api/v1/auth/verify-otp
Content-Type: application/json

{
  "email": "owner@test.com",
  "otp": "485493"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "OTP verified",
  "data": {
    "reset_token": "eyJtZXNzYWdlIjp7InVzZXJfaWQiOjEsIm90cF9pZCI6N30sInB1cnBvc2UiOiJwYXNzd29yZF9yZXNldCIsImV4cGlyeURhdGUiOiIyMDI2LTExLTA4VDE1OjA1OjQ2Ljc3OVoifQ.NCoKEyfV5cyEd2WBTIp3DOwN-1XWutKYv7gybOizeRs"
  }
}
```

❌ **400 Bad Request** · Wrong OTP (`data.tries_left`)

<details><summary>Request body</summary>

```json
{
  "email": "owner@test.com",
  "otp": "000000"
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Wrong OTP. 4 tries left",
  "data": {
    "tries_left": 4
  }
}
```

❌ **400 Bad Request** · No valid OTP for this email / expired

<details><summary>Request body</summary>

```json
{
  "email": "nobody@test.com",
  "otp": "123456"
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "OTP is invalid or expired. Please request a new OTP",
  "data": null
}
```

❌ **422 Validation failed** · OTP not 6 digits

<details><summary>Request body</summary>

```json
{
  "email": "owner@test.com",
  "otp": "12"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "otp",
        "message": "The OTP field format is invalid"
      }
    ]
  }
}
```

❌ **400 · 5th wrong OTP**

```json
{
  "success": false,
  "status_code": 400,
  "message": "Too many wrong attempts. Please request a new OTP",
  "data": null
}
```

---

### POST /auth/reset-password

**③ Set new password** · 🌐 Public

Sets the password and logs the user out of **all** devices. The app then opens Login.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `reset_token` | string | yes | From step ② |
| `password` | string | yes | 6–64 chars |
| `password_confirmation` | string | yes | Must equal `password` |

**Example request**

```http
POST /api/v1/auth/reset-password
Content-Type: application/json

{
  "reset_token": "eyJtZXNzYWdlIjp7InVzZXJfaWQiOjEsIm90cF9pZCI6N30sInB1cnBvc2UiOiJwYXNzd29yZF9yZXNldCIsImV4cGlyeURhdGUiOiIyMDI2LTExLTA4VDE1OjA1OjQ2Ljc3OVoifQ.NCoKEyfV5cyEd2WBTIp3DOwN-1XWutKYv7gybOizeRs",
  "password": "secret123",
  "password_confirmation": "secret123"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Password changed. Please log in",
  "data": null
}
```

❌ **400 Bad Request** · Invalid, expired or already used token

<details><summary>Request body</summary>

```json
{
  "reset_token": "abc.def",
  "password": "secret123",
  "password_confirmation": "secret123"
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Reset session expired. Please start again",
  "data": null
}
```

---

## 6. Users

All users are equal (no roles). These endpoints manage **other** users only: the logged-in user is never listed, and any `/users/:id` call with your own id returns `400`.

### GET /users

**List users** · 🔒 Bearer token

Newest first (since 2026-11-16).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name or phone |
| `active` | boolean | no | `true` / `false` |

**Example request**

```http
GET /api/v1/users?page=1&limit=20&search=Mun
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Users fetched successfully",
  "data": {
    "items": [
      {
        "id": "019a6b2c-1006-7006-8006-000000000006",
        "name": "Munshi Kalam",
        "phone": "9000074686",
        "email": "munshi746864@test.com",
        "locale": "bn",
        "theme_mode": "system",
        "accent_color": "blue",
        "is_active": true,
        "last_login_at": null,
        "created_at": "2026-11-08T14:55:46.000Z",
        "updated_at": "2026-11-08T14:55:46.000Z"
      },
      {
        "id": "019a6b2c-1002-7002-8002-000000000002",
        "name": "Munshi Kalam Sheikh",
        "phone": "9000069860",
        "email": null,
        "locale": "en",
        "theme_mode": "system",
        "accent_color": "blue",
        "is_active": true,
        "last_login_at": null,
        "created_at": "2026-11-08T14:21:38.000Z",
        "updated_at": "2026-11-08T14:21:38.000Z"
      }
    ],
    "page": 1,
    "limit": 20,
    "total": 5,
    "last_page": 1
  }
}
```

---

### POST /users

**Add a user** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars |
| `phone` | string | yes | 10 digits, unique |
| `email` | string \| null | no | Unique. Needed for forgot-password |
| `password` | string | yes | 6–64 chars |

**Example request**

```http
POST /api/v1/users
Content-Type: application/json

{
  "name": "Munshi Kalam",
  "phone": "9000074686",
  "email": "munshi746864@test.com",
  "password": "secret123",
  "locale": "bn"
}
```

**Responses**

✅ **201 Created** · Created

```json
{
  "success": true,
  "status_code": 201,
  "message": "User created successfully",
  "data": {
    "id": "019a6b2c-1006-7006-8006-000000000006",
    "name": "Munshi Kalam",
    "phone": "9000074686",
    "email": "munshi746864@test.com",
    "locale": "bn",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": null,
    "created_at": "2026-11-08T14:55:46.000Z",
    "updated_at": "2026-11-08T14:55:46.000Z"
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "name": "X",
  "phone": "9876543210",
  "password": "123"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "phone",
        "message": "This phone is already taken"
      },
      {
        "field": "password",
        "message": "The password field must have at least 6 characters"
      }
    ]
  }
}
```

---

### GET /users/:id

**Get a user** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "User fetched successfully",
  "data": {
    "id": "019a6b2c-1006-7006-8006-000000000006",
    "name": "Munshi Kalam",
    "phone": "9000074686",
    "email": "munshi746864@test.com",
    "locale": "bn",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": null,
    "created_at": "2026-11-08T14:55:46.000Z",
    "updated_at": "2026-11-08T14:55:46.000Z"
  }
}
```

❌ **400 Bad Request** · Your own id

```json
{
  "success": false,
  "status_code": 400,
  "message": "Use My Profile to change your own details",
  "data": null
}
```

❌ **404 Not Found** · Not found

```json
{
  "success": false,
  "status_code": 404,
  "message": "Record not found",
  "data": null
}
```

---

### PUT /users/:id

**Edit a user** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | — |
| `phone` | string | yes | Unique |
| `email` | string \| null | no | Unique |

**Example request**

```http
PUT /api/v1/users/019a6b2c-1006-7006-8006-000000000006
Content-Type: application/json

{
  "name": "Munshi Kalam Sheikh",
  "phone": "9000074686",
  "email": null
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "User updated successfully",
  "data": {
    "id": "019a6b2c-1006-7006-8006-000000000006",
    "name": "Munshi Kalam Sheikh",
    "phone": "9000074686",
    "email": null,
    "locale": "bn",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": null,
    "created_at": "2026-11-08T14:55:46.000Z",
    "updated_at": "2026-11-08T14:55:46.947Z"
  }
}
```

---

### PATCH /users/:id/status

**Activate / deactivate a user** · 🔒 Bearer token

Deactivating logs the user out of all devices.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `is_active` | boolean | yes | — |

**Example request**

```http
PATCH /api/v1/users/019a6b2c-1006-7006-8006-000000000006/status
Content-Type: application/json

{
  "is_active": false
}
```

**Responses**

✅ **200 OK** · Deactivated

```json
{
  "success": true,
  "status_code": 200,
  "message": "User deactivated",
  "data": {
    "id": "019a6b2c-1006-7006-8006-000000000006",
    "name": "Munshi Kalam Sheikh",
    "phone": "9000074686",
    "email": null,
    "locale": "bn",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": false,
    "last_login_at": null,
    "created_at": "2026-11-08T14:55:46.000Z",
    "updated_at": "2026-11-08T14:55:46.955Z"
  }
}
```

✅ **200 OK** · Activated

```json
{
  "success": true,
  "status_code": 200,
  "message": "User activated",
  "data": {
    "id": "019a6b2c-1006-7006-8006-000000000006",
    "name": "Munshi Kalam Sheikh",
    "phone": "9000074686",
    "email": null,
    "locale": "bn",
    "theme_mode": "system",
    "accent_color": "blue",
    "is_active": true,
    "last_login_at": null,
    "created_at": "2026-11-08T14:55:46.000Z",
    "updated_at": "2026-11-08T14:55:46.961Z"
  }
}
```

---

### PUT /users/:id/password

**Reset a user's password** · 🔒 Bearer token

Logs that user out of all devices.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `password` | string | yes | 6–64 chars |
| `password_confirmation` | string | yes | — |

**Example request**

```http
PUT /api/v1/users/019a6b2c-1006-7006-8006-000000000006/password
Content-Type: application/json

{
  "password": "newpass1",
  "password_confirmation": "newpass1"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Password reset. The user was logged out of all devices",
  "data": null
}
```

---

## 7. Products

A product has a **name and a price** only (no unit, no cost).

### GET /products

**List products** · 🔒 Bearer token

Newest first (since 2026-11-16; was active first, then by name).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name |
| `active` | boolean | no | — |

**Example request**

```http
GET /api/v1/products?page=1&limit=20&search=Brick&active=true
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Products fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "name": "Fly Ash Brick 9×4×2.5",
        "default_price": "5.80",
        "notes": null,
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z"
      },
      {
        "id": "01a1defe-5547-7071-9a01-8b1d05a53958",
        "name": "Fly Ash Brick 9×4×3",
        "default_price": "6.50",
        "notes": null,
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z"
      }
    ],
    "page": 1,
    "limit": 20,
    "total": 2,
    "last_page": 1
  }
}
```

---

### POST /products

**Add a product** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars, unique |
| `default_price` | money | yes | ≥ 0, 2 decimals |
| `notes` | string \| null | no | max 500 |

**Example request**

```http
POST /api/v1/products
Content-Type: application/json

{
  "name": "Fly Ash Brick 10x5x3 744255",
  "default_price": "7.00",
  "notes": "Premium size"
}
```

**Responses**

✅ **201 Created** · Created

```json
{
  "success": true,
  "status_code": 201,
  "message": "Product created successfully",
  "data": {
    "id": "01a1df18-1d2f-7001-8791-651e3a6198b3",
    "name": "Fly Ash Brick 10x5x3 744255",
    "default_price": "7.00",
    "notes": "Premium size",
    "is_active": true,
    "created_at": "2026-11-15T12:04:21.000Z",
    "updated_at": "2026-11-15T12:04:21.000Z"
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "name": "Fly Ash Brick 9×4×2.5",
  "default_price": "abc"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "name",
        "message": "This name is already taken"
      },
      {
        "field": "default_price",
        "message": "The default price field must be a number"
      }
    ]
  }
}
```

---

### GET /products/:id

**Get a product** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Product fetched successfully",
  "data": {
    "id": "01a1df18-1d2f-7001-8791-651e3a6198b3",
    "name": "Fly Ash Brick 10x5x3 744255",
    "default_price": "7.00",
    "notes": "Premium size",
    "is_active": true,
    "created_at": "2026-11-15T12:04:21.000Z",
    "updated_at": "2026-11-15T12:04:21.000Z"
  }
}
```

---

### PUT /products/:id

**Edit a product** · 🔒 Bearer token

Same body as create. Old sales keep their price snapshot.

**Example request**

```http
PUT /api/v1/products/01a1df18-1d2f-7001-8791-651e3a6198b3
Content-Type: application/json

{
  "name": "Fly Ash Brick 10x5x3 744255",
  "default_price": 7.25
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Product updated successfully",
  "data": {
    "id": "01a1df18-1d2f-7001-8791-651e3a6198b3",
    "name": "Fly Ash Brick 10x5x3 744255",
    "default_price": "7.25",
    "notes": null,
    "is_active": true,
    "created_at": "2026-11-15T12:04:21.000Z",
    "updated_at": "2026-11-15T12:04:28.000Z"
  }
}
```

---

### PATCH /products/:id/status

**Activate / deactivate** · 🔒 Bearer token

Inactive products are hidden from the sale form but stay in old sales.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `is_active` | boolean | yes | — |

**Example request**

```http
PATCH /api/v1/products/01a1df18-1d2f-7001-8791-651e3a6198b3/status
Content-Type: application/json

{
  "is_active": false
}
```

**Responses**

✅ **200 OK** · Deactivated

```json
{
  "success": true,
  "status_code": 200,
  "message": "Product deactivated",
  "data": {
    "id": "01a1df18-1d2f-7001-8791-651e3a6198b3",
    "name": "Fly Ash Brick 10x5x3 744255",
    "default_price": "7.25",
    "notes": null,
    "is_active": false,
    "created_at": "2026-11-15T12:04:21.000Z",
    "updated_at": "2026-11-15T12:04:30.142Z"
  }
}
```

---

### DELETE /products/:id

**Delete a product** · 🔒 Bearer token

Only if the product was never used in a sale.

**Responses**

✅ **200 OK** · Deleted

```json
{
  "success": true,
  "status_code": 200,
  "message": "Product deleted successfully",
  "data": null
}
```

❌ **409 Conflict** · Used in sales

```json
{
  "success": false,
  "status_code": 409,
  "message": "Product is used in sales. Deactivate it instead",
  "data": null
}
```

---

## 8. Customers

Every customer response includes `total_sales`, `total_paid`, `total_due`, `booking_due` and `sales_count`: delivered sales **and open bookings** (a booking's due is owed on delivery); cancelled and deleted sales do not count. `booking_due` is the part of `total_due` on open (not yet delivered) bookings; the due on delivered sales is `total_due − booking_due`. `has_due=true` uses the same rule. The phone is optional.

### GET /customers

**List customers** · 🔒 Bearer token

Newest first (`created_at desc, id desc`); with `has_due=true` sorted by highest due.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name or phone |
| `has_due` | boolean | no | Only customers with dues |
| `active` | boolean | no | — |

**Example request**

```http
GET /api/v1/customers?page=1&limit=20&search=Traders
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customers fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-554d-757a-bed5-e5f3f79f06bc",
        "name": "Rahim Biswas Traders",
        "phone": "9830000000",
        "address": "Basirhat, North 24 Parganas",
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "total_sales": "60000.00",
        "total_paid": "60000.00",
        "total_due": "0.00"
      },
      {
        "id": "01a1defe-5555-72dd-bd0d-05587c33bc8f",
        "name": "Monirul Ghosh Traders",
        "phone": "9830031676",
        "address": "Habra, North 24 Parganas",
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "total_sales": "33098.00",
        "total_paid": "0.00",
        "total_due": "33098.00",
        "booking_due": "0.00"
      }
    ],
    "page": 1,
    "limit": 20,
    "total": 8,
    "last_page": 1
  }
}
```

✅ **200 OK** · Customers with dues

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customers fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-557a-70bb-8ca6-9e59a8ddd1e5",
        "name": "Bikash Ghosh Traders",
        "phone": "9830221732",
        "address": "Ashoknagar, North 24 Parganas",
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "total_sales": "196634.00",
        "total_paid": "131669.00",
        "total_due": "64965.00"
      },
      {
        "id": "01a1defe-5553-73ad-aeb2-6c45b1c8b9e7",
        "name": "Sujit Sheikh",
        "phone": "9830023757",
        "address": "Basirhat, North 24 Parganas",
        "is_active": true,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "total_sales": "59584.00",
        "total_paid": "0.00",
        "total_due": "59584.00"
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 23,
    "last_page": 12
  }
}
```

---

### POST /customers

**Add a customer** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars |
| `phone` | string \| null | no | 10 digits, starts with 6–9; unique when given |
| `address` | string \| null | no | max 500 |

**Example request**

```http
POST /api/v1/customers
Content-Type: application/json

{
  "name": "Habib Enterprise",
  "phone": "9774425511",
  "address": "Barasat, North 24 Pgs"
}
```

**Responses**

✅ **201 Created** · Created

```json
{
  "success": true,
  "status_code": 201,
  "message": "Customer created successfully",
  "data": {
    "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "name": "Habib Enterprise",
    "phone": "9774425511",
    "address": "Barasat, North 24 Pgs",
    "is_active": true,
    "created_at": "2026-11-15T12:04:44.000Z",
    "updated_at": "2026-11-15T12:04:44.000Z",
    "total_sales": "0.00",
    "total_paid": "0.00",
    "total_due": "0.00"
  }
}
```

✅ **201 Created** · Created without a phone

<details><summary>Request body</summary>

```json
{
  "name": "Walk-in Customer"
}
```

</details>

```json
{
  "success": true,
  "status_code": 201,
  "message": "Customer created successfully",
  "data": {
    "id": "01a1df18-7d49-7780-aa20-dafc9100dadd",
    "name": "Walk-in Customer",
    "phone": null,
    "address": null,
    "is_active": true,
    "created_at": "2026-11-15T12:04:46.000Z",
    "updated_at": "2026-11-15T12:04:46.000Z",
    "total_sales": "0.00",
    "total_paid": "0.00",
    "total_due": "0.00"
  }
}
```

❌ **422 Validation failed** · Phone already used → `data.existing_customer_id`

<details><summary>Request body</summary>

```json
{
  "name": "Someone",
  "phone": "9774425511"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "phone",
        "message": "This phone belongs to Habib Enterprise"
      }
    ],
    "existing_customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f"
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "name": "",
  "phone": "123"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "name",
        "message": "The name field is required"
      },
      {
        "field": "phone",
        "message": "The phone field format is invalid"
      }
    ]
  }
}
```

---

### GET /customers/:id

**Get a customer** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer fetched successfully",
  "data": {
    "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "name": "Habib Enterprise",
    "phone": "9774425511",
    "address": "Barasat, North 24 Pgs",
    "is_active": true,
    "created_at": "2026-11-15T12:04:44.000Z",
    "updated_at": "2026-11-15T12:04:44.000Z",
    "total_sales": "0.00",
    "total_paid": "0.00",
    "total_due": "0.00"
  }
}
```

---

### PUT /customers/:id

**Edit a customer** · 🔒 Bearer token

Same body as create.

**Example request**

```http
PUT /api/v1/customers/01a1df18-7550-7746-ba51-d5c531502c1f
Content-Type: application/json

{
  "name": "Habib Enterprise",
  "phone": "9774425511",
  "address": "Habra"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer updated successfully",
  "data": {
    "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "name": "Habib Enterprise",
    "phone": "9774425511",
    "address": "Habra",
    "is_active": true,
    "created_at": "2026-11-15T12:04:44.000Z",
    "updated_at": "2026-11-15T12:04:54.000Z",
    "total_sales": "0.00",
    "total_paid": "0.00",
    "total_due": "0.00"
  }
}
```

---

### PATCH /customers/:id/status

**Activate / deactivate** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `is_active` | boolean | yes | — |

**Example request**

```http
PATCH /api/v1/customers/01a1df18-7d49-7780-aa20-dafc9100dadd/status
Content-Type: application/json

{
  "is_active": false
}
```

**Responses**

✅ **200 OK** · Deactivated

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer deactivated",
  "data": {
    "id": "01a1df18-7d49-7780-aa20-dafc9100dadd",
    "name": "Walk-in Customer",
    "phone": null,
    "address": null,
    "is_active": false,
    "created_at": "2026-11-15T12:04:46.000Z",
    "updated_at": "2026-11-15T12:04:56.000Z",
    "total_sales": "0.00",
    "total_paid": "0.00",
    "total_due": "0.00"
  }
}
```

---

### DELETE /customers/:id

**Delete a customer** · 🔒 Bearer token

Only if the customer has no sales.

**Responses**

✅ **200 OK** · Deleted

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer deleted successfully",
  "data": null
}
```

❌ **409 Conflict** · Has sales

```json
{
  "success": false,
  "status_code": 409,
  "message": "Customer has sales. Deactivate them instead",
  "data": null
}
```

---

### GET /customers/:id/sales

**A customer's sales** · 🔒 Bearer token

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |

**Example request**

```http
GET /api/v1/customers/01a1defe-5560-74ce-a26c-8ffe2d4867cf/sales?page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Customer sales fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5716-74ec-bc5b-7bc2bbf36cc0",
        "invoice_no": "INV-000030",
        "type": "booking",
        "status": "booked",
        "customer_id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
        "sale_date": "2026-11-15",
        "delivered_date": null,
        "subtotal": "19320.00",
        "transport_charge": "0.00",
        "discount": "500.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "18820.00",
        "paid_amount": "18820.00",
        "due_amount": "0.00",
        "payment_status": "paid",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "customer": {
          "id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
          "name": "Tapas Ali Traders",
          "phone": "9830095028"
        }
      },
      {
        "id": "01a1defe-58dd-738c-af9a-81fd4096857b",
        "invoice_no": "INV-000074",
        "type": "instant",
        "status": "delivered",
        "customer_id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
        "sale_date": "2026-10-28",
        "delivered_date": "2026-10-28",
        "subtotal": "1700.00",
        "transport_charge": "0.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "1700.00",
        "paid_amount": "680.00",
        "due_amount": "1020.00",
        "payment_status": "partial",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:13.000Z",
        "updated_at": "2026-11-15T11:36:13.000Z",
        "customer": {
          "id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
          "name": "Tapas Ali Traders",
          "phone": "9830095028"
        }
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 5,
    "last_page": 3
  }
}
```

---

## 9. Sales

Types: **instant** (delivered now) and **booking** (delivered later). Status: `booked` → `delivered` or `cancelled`. Payment status: `due` · `partial` · `paid`.

All totals are calculated by the server: `subtotal = Σ qty × unit_price`, `taxable = subtotal + transport_charge − discount`, `tax_amount = taxable × tax_percent ÷ 100`, `total = taxable + tax_amount`, `due_amount = total − paid_amount`. The product name and unit price are **snapshots** saved on each line. There is no cost and no profit on a sale.

### GET /sales

**List sales** · 🔒 Bearer token

Newest first by creation time (`created_at desc, id desc`, since 2026-11-29; was by sale date). Each item includes `customer { id, name, phone }`.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Invoice no., customer name or phone |
| `type` | enum | no | `instant` · `booking` |
| `status` | enum | no | `paid` · `partial` · `due` (delivered sales by payment) · `booked` · `delivered` · `cancelled` |
| `from` | date | no | Sale date from |
| `to` | date | no | Sale date to |

**Example request**

```http
GET /api/v1/sales?page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sales fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5716-74ec-bc5b-7bc2bbf36cc0",
        "invoice_no": "INV-000030",
        "type": "booking",
        "status": "booked",
        "customer_id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
        "sale_date": "2026-11-15",
        "delivered_date": null,
        "subtotal": "19320.00",
        "transport_charge": "0.00",
        "discount": "500.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "18820.00",
        "paid_amount": "18820.00",
        "due_amount": "0.00",
        "payment_status": "paid",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "customer": {
          "id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
          "name": "Tapas Ali Traders",
          "phone": "9830095028"
        }
      },
      {
        "id": "01a1defe-56a8-717a-8e3a-a0648af32316",
        "invoice_no": "INV-000020",
        "type": "instant",
        "status": "delivered",
        "customer_id": "01a1defe-555e-7316-a9fe-47d619751d38",
        "sale_date": "2026-11-15",
        "delivered_date": "2026-11-15",
        "subtotal": "13000.00",
        "transport_charge": "800.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "13800.00",
        "paid_amount": "13800.00",
        "due_amount": "0.00",
        "payment_status": "paid",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "customer": {
          "id": "01a1defe-555e-7316-a9fe-47d619751d38",
          "name": "Monirul Roy",
          "phone": "9830087109"
        }
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 80,
    "last_page": 40
  }
}
```

✅ **200 OK** · With filters

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sales fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5716-74ec-bc5b-7bc2bbf36cc0",
        "invoice_no": "INV-000030",
        "type": "booking",
        "status": "booked",
        "customer_id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
        "sale_date": "2026-11-15",
        "delivered_date": null,
        "subtotal": "19320.00",
        "transport_charge": "0.00",
        "discount": "500.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "18820.00",
        "paid_amount": "18820.00",
        "due_amount": "0.00",
        "payment_status": "paid",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:12.000Z",
        "updated_at": "2026-11-15T11:36:12.000Z",
        "customer": {
          "id": "01a1defe-5560-74ce-a26c-8ffe2d4867cf",
          "name": "Tapas Ali Traders",
          "phone": "9830095028"
        }
      },
      {
        "id": "01a1defe-5836-754f-9a2f-ce39032c5628",
        "invoice_no": "INV-000058",
        "type": "booking",
        "status": "booked",
        "customer_id": "01a1defe-5576-77f9-bfd0-dcb35110188b",
        "sale_date": "2026-11-05",
        "delivered_date": null,
        "subtotal": "34032.00",
        "transport_charge": "800.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "34832.00",
        "paid_amount": "0.00",
        "due_amount": "34832.00",
        "payment_status": "due",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T11:36:13.000Z",
        "updated_at": "2026-11-15T11:36:13.000Z",
        "customer": {
          "id": "01a1defe-5576-77f9-bfd0-dcb35110188b",
          "name": "Monirul Das",
          "phone": "9830205894"
        }
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 2,
    "last_page": 1
  }
}
```

---

### POST /sales

**Create a sale or booking** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `type` | enum | yes | `instant` · `booking` |
| `customer_id` | uuid | one of | Existing customer |
| `new_customer` | object | one of | `{ name, phone?, address? }`: creates the customer inline |
| `sale_date` | date | no | Default today, not in the future |
| `items` | array | yes | 1–50 items |
| `items[].product_id` | uuid | yes | Existing product |
| `items[].quantity` | number | yes | > 0, 2 decimals |
| `items[].unit_price` | money | no | Default: the product's price |
| `transport_charge` | money | no | Default 0 |
| `discount` | money | no | Default 0, ≤ subtotal + transport |
| `tax_percent` | number | no | 0–100, 2 decimals, default 0. Charged on subtotal + transport − discount |
| `payment` | object | no | `{ amount, method?, note? }`: money received now (the advance for bookings), ≤ total |
| `notes` | string \| null | no | max 1000 |

**Example request**

```http
POST /api/v1/sales
Content-Type: application/json

{
  "type": "instant",
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 5000
    },
    {
      "product_id": "01a1defe-5547-7071-9a01-8b1d05a53958",
      "quantity": 100,
      "unit_price": "45.00"
    }
  ],
  "transport_charge": 1500,
  "discount": 500,
  "tax_percent": 5,
  "payment": {
    "amount": 10000,
    "method": "upi",
    "note": "Paid on spot"
  },
  "notes": "Deliver before noon"
}
```

**Responses**

✅ **201 Created** · Instant sale with 5% tax (full response)

```json
{
  "success": true,
  "status_code": 201,
  "message": "Sale saved successfully",
  "data": {
    "id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
    "invoice_no": "INV-000081",
    "type": "instant",
    "status": "delivered",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "33500.00",
    "transport_charge": "1500.00",
    "discount": "500.00",
    "tax_percent": "5.00",
    "tax_amount": "1725.00",
    "total": "36225.00",
    "paid_amount": "10000.00",
    "due_amount": "26225.00",
    "payment_status": "partial",
    "notes": "Deliver before noon",
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:13.000Z",
    "updated_at": "2026-11-15T12:05:13.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df18-e516-71ac-88cb-238efb4bef9f",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "5000.00",
        "unit_price": "5.80",
        "line_total": "29000.00",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z"
      },
      {
        "id": "01a1df18-e517-7161-b551-b54ec274e270",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5547-7071-9a01-8b1d05a53958",
        "product_name": "Fly Ash Brick 9×4×3",
        "quantity": "100.00",
        "unit_price": "45.00",
        "line_total": "4500.00",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-e518-753c-807d-6fd47b11bb70",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "10000.00",
        "payment_date": "2026-11-15",
        "method": "upi",
        "note": "Paid on spot",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

✅ **201 Created** · Booking with a new customer and an advance

<details><summary>Request body</summary>

```json
{
  "type": "booking",
  "new_customer": {
    "name": "Salam Construction",
    "phone": "9874425522",
    "address": "Deganga"
  },
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 3000
    }
  ],
  "payment": {
    "amount": 5000,
    "method": "cash",
    "note": "Advance"
  }
}
```

</details>

```json
{
  "success": true,
  "status_code": 201,
  "message": "Sale saved successfully",
  "data": {
    "id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
    "invoice_no": "INV-000082",
    "type": "booking",
    "status": "booked",
    "customer_id": "01a1df18-ed20-719a-beee-64a131e58088",
    "sale_date": "2026-11-15",
    "delivered_date": null,
    "subtotal": "17400.00",
    "transport_charge": "0.00",
    "discount": "0.00",
    "tax_percent": "0.00",
    "tax_amount": "0.00",
    "total": "17400.00",
    "paid_amount": "5000.00",
    "due_amount": "12400.00",
    "payment_status": "partial",
    "notes": null,
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:15.000Z",
    "updated_at": "2026-11-15T12:05:15.000Z",
    "customer": {
      "id": "01a1df18-ed20-719a-beee-64a131e58088",
      "name": "Salam Construction",
      "phone": "9874425522",
      "address": "Deganga"
    },
    "items": [
      {
        "id": "01a1df18-ed24-7223-93cb-927bb8f42bcd",
        "sale_id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "3000.00",
        "unit_price": "5.80",
        "line_total": "17400.00",
        "created_at": "2026-11-15T12:05:15.000Z",
        "updated_at": "2026-11-15T12:05:15.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-ed25-743f-aaa5-3a388e78b765",
        "sale_id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
        "amount": "5000.00",
        "payment_date": "2026-11-15",
        "method": "cash",
        "note": "Advance",
        "created_at": "2026-11-15T12:05:15.000Z",
        "updated_at": "2026-11-15T12:05:15.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "type": "gift",
  "items": [],
  "sale_date": "2099-01-01",
  "tax_percent": 150
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "type",
        "message": "The selected type is invalid"
      },
      {
        "field": "sale_date",
        "message": "The sale date field cannot be a future date"
      },
      {
        "field": "items",
        "message": "The items field must have at least 1 item(s)"
      },
      {
        "field": "tax_percent",
        "message": "The tax_percent field must not be greater than 100"
      }
    ]
  }
}
```

❌ **422 Validation failed** · Neither customer_id nor new_customer

<details><summary>Request body</summary>

```json
{
  "type": "instant",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ]
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "customer_id",
        "message": "Select a customer or add a new one"
      }
    ]
  }
}
```

❌ **422 Validation failed** · new_customer phone already exists → `existing_customer_id`

<details><summary>Request body</summary>

```json
{
  "type": "instant",
  "new_customer": {
    "name": "X",
    "phone": "9774425511"
  },
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ]
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "new_customer.phone",
        "message": "This phone belongs to Habib Enterprise"
      }
    ],
    "existing_customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f"
  }
}
```

❌ **400 Bad Request** · Payment more than total

<details><summary>Request body</summary>

```json
{
  "type": "instant",
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ],
  "payment": {
    "amount": 100000
  }
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Payments (₹100000.00) cannot be more than the total (₹58.00)",
  "data": null
}
```

❌ **400 Bad Request** · Discount more than subtotal + transport

<details><summary>Request body</summary>

```json
{
  "type": "instant",
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ],
  "discount": 50000
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Discount cannot be more than subtotal + transport charge",
  "data": null
}
```

---

### GET /sales/:id

**Get a sale** · 🔒 Bearer token

`payments` are newest first (since 2026-11-16).

Full sale with `customer`, `items`, `payments` (each with `created_by`) and `created_by`.

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sale fetched successfully",
  "data": {
    "id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
    "invoice_no": "INV-000081",
    "type": "instant",
    "status": "delivered",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "33500.00",
    "transport_charge": "1500.00",
    "discount": "500.00",
    "tax_percent": "5.00",
    "tax_amount": "1725.00",
    "total": "36225.00",
    "paid_amount": "10000.00",
    "due_amount": "26225.00",
    "payment_status": "partial",
    "notes": "Deliver before noon",
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:13.000Z",
    "updated_at": "2026-11-15T12:05:13.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df18-e516-71ac-88cb-238efb4bef9f",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "5000.00",
        "unit_price": "5.80",
        "line_total": "29000.00",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z"
      },
      {
        "id": "01a1df18-e517-7161-b551-b54ec274e270",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5547-7071-9a01-8b1d05a53958",
        "product_name": "Fly Ash Brick 9×4×3",
        "quantity": "100.00",
        "unit_price": "45.00",
        "line_total": "4500.00",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-e518-753c-807d-6fd47b11bb70",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "10000.00",
        "payment_date": "2026-11-15",
        "method": "upi",
        "note": "Paid on spot",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

❌ **404 Not Found** · Not found or deleted

```json
{
  "success": false,
  "status_code": 404,
  "message": "Record not found",
  "data": null
}
```

---

### PUT /sales/:id

**Edit a sale** · 🔒 Bearer token

Same body as create **without** `type` and `payment`. Items are replaced and totals recalculated. Rejected if the new total is less than what was already paid, or if the sale is cancelled.

**Example request**

```http
PUT /api/v1/sales/01a1df18-e50c-7553-94d2-c89f9f1ca36f
Content-Type: application/json

{
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 6000
    }
  ],
  "transport_charge": 1500,
  "discount": 0,
  "tax_percent": 5,
  "notes": "Quantity increased"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sale updated successfully",
  "data": {
    "id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
    "invoice_no": "INV-000081",
    "type": "instant",
    "status": "delivered",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "34800.00",
    "transport_charge": "1500.00",
    "discount": "0.00",
    "tax_percent": "5.00",
    "tax_amount": "1815.00",
    "total": "38115.00",
    "paid_amount": "10000.00",
    "due_amount": "28115.00",
    "payment_status": "partial",
    "notes": "Quantity increased",
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:13.000Z",
    "updated_at": "2026-11-15T12:05:39.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df19-4cfd-70e6-af45-49ac91d25fe0",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "6000.00",
        "unit_price": "5.80",
        "line_total": "34800.00",
        "created_at": "2026-11-15T12:05:39.000Z",
        "updated_at": "2026-11-15T12:05:39.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-e518-753c-807d-6fd47b11bb70",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "10000.00",
        "payment_date": "2026-11-15",
        "method": "upi",
        "note": "Paid on spot",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

❌ **400 Bad Request** · New total below paid amount

<details><summary>Request body</summary>

```json
{
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ]
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Payments (₹10000.00) cannot be more than the total (₹58.00)",
  "data": null
}
```

❌ **400 Bad Request** · Cancelled sale

<details><summary>Request body</summary>

```json
{
  "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
  "items": [
    {
      "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
      "quantity": 10
    }
  ]
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "A cancelled sale cannot be edited",
  "data": null
}
```

---

### DELETE /sales/:id

**Delete a sale** · 🔒 Bearer token

Soft delete: removed from lists, totals and reports.

**Responses**

✅ **200 OK** · Deleted

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sale deleted successfully",
  "data": null
}
```

---

### POST /sales/:id/deliver

**Deliver everything left of a booking** · 🔒 Bearer token

Saves one delivery with every item's remaining quantity (all of it when nothing was delivered yet), so the booking becomes `delivered`. Since 2026-11-27 the detail also has `items[].delivered_quantity` and `deliveries` (see [POST /sales/:id/deliveries](#post-salesiddeliveries)).

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `delivered_date` | date | no | Default today, ≥ sale date, not future |

**Example request**

```http
POST /api/v1/sales/01a1df18-ed21-7054-8fcc-d3e503f72e1a/deliver
Content-Type: application/json

{
  "delivered_date": "2026-11-15"
}
```

**Responses**

✅ **200 OK** · Delivered

```json
{
  "success": true,
  "status_code": 200,
  "message": "Marked as delivered",
  "data": {
    "id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
    "invoice_no": "INV-000082",
    "type": "booking",
    "status": "delivered",
    "customer_id": "01a1df18-ed20-719a-beee-64a131e58088",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "17400.00",
    "transport_charge": "0.00",
    "discount": "0.00",
    "tax_percent": "0.00",
    "tax_amount": "0.00",
    "total": "17400.00",
    "paid_amount": "5000.00",
    "due_amount": "12400.00",
    "payment_status": "partial",
    "notes": null,
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:15.000Z",
    "updated_at": "2026-11-15T12:05:49.000Z",
    "customer": {
      "id": "01a1df18-ed20-719a-beee-64a131e58088",
      "name": "Salam Construction",
      "phone": "9874425522",
      "address": "Deganga"
    },
    "items": [
      {
        "id": "01a1df18-ed24-7223-93cb-927bb8f42bcd",
        "sale_id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "3000.00",
        "unit_price": "5.80",
        "line_total": "17400.00",
        "created_at": "2026-11-15T12:05:15.000Z",
        "updated_at": "2026-11-15T12:05:15.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-ed25-743f-aaa5-3a388e78b765",
        "sale_id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
        "amount": "5000.00",
        "payment_date": "2026-11-15",
        "method": "cash",
        "note": "Advance",
        "created_at": "2026-11-15T12:05:15.000Z",
        "updated_at": "2026-11-15T12:05:15.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

❌ **400 Bad Request** · Not a booked sale

<details><summary>Request body</summary>

```json
{}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Only a booked sale can be marked as delivered",
  "data": null
}
```

---

### POST /sales/:id/deliveries

**Add a (partial) delivery** · 🔒 Bearer token

One delivery of a booked sale: a date, how much of each item and a note. A booking can be delivered over several days (e.g. book 500, deliver 100, 250, 150). When nothing is left, the sale becomes `delivered` (its `delivered_date` is the last delivery's date).

Since 2026-12-10 a delivery may be more than what is left (the customer took extra). The extra is billed: the item's `quantity` grows to the total delivered and `line_total`, `subtotal`, `total` and `due` go up (e.g. book 10,000 × ₹6, deliver 10,320 → the line becomes 10,320 × ₹6 = ₹61,920). Deleting that delivery later does not shrink the quantity back; edit the sale to correct it.

Each delivery's `amount` is its share of the sale total, with tax: `total × delivered value ÷ subtotal`, rounded cumulatively so the amounts always add up. Reports count booking revenue on each delivery's `delivered_date`.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `delivered_date` | date | no | Default today, ≥ sale date, not future |
| `note` | string | no | Max 500, nullable |
| `items` | array | yes | 1–50 rows, distinct `sale_item_id` |
| `items[].sale_item_id` | id | yes | An item of this sale |
| `items[].quantity` | number | yes | ≥ 0, 2 decimals; more than remaining bills the extra (see above); zero rows are skipped, at least one must be > 0 |

**Example request**

```http
POST /api/v1/sales/01a1df18-ed21-7054-8fcc-d3e503f72e1a/deliveries
Content-Type: application/json

{
  "delivered_date": "2026-11-20",
  "note": "First truck",
  "items": [
    { "sale_item_id": "01a1df18-ed24-7223-93cb-927bb8f42bcd", "quantity": 1000 }
  ]
}
```

**Responses**

✅ **200 OK** · `"Delivery saved"`. `data` is the full sale (as [GET /sales/:id](#get-salesid)); the new parts:

```json
{
  "status": "booked",
  "items": [
    {
      "id": "01a1df18-ed24-7223-93cb-927bb8f42bcd",
      "product_name": "Fly Ash Brick 9×4×2.5",
      "quantity": "3000.00",
      "delivered_quantity": "1000.00",
      "unit_price": "5.80",
      "line_total": "17400.00"
    }
  ],
  "deliveries": [
    {
      "id": "01a1df30-0a11-7c4e-9a52-1f0c4b7d2e10",
      "sale_id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
      "delivered_date": "2026-11-20",
      "amount": "5800.00",
      "note": "First truck",
      "items": [
        {
          "id": "01a1df30-0a12-7d01-8b3e-6c2a9f4e1b22",
          "sale_delivery_id": "01a1df30-0a11-7c4e-9a52-1f0c4b7d2e10",
          "sale_item_id": "01a1df18-ed24-7223-93cb-927bb8f42bcd",
          "quantity": "1000.00",
          "line_total": "5800.00"
        }
      ],
      "created_by": { "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb", "name": "Test Owner" }
    }
  ]
}
```

`deliveries` is newest first.

❌ **400 Bad Request**

| Message key | Message (en) |
|---|---|
| `sales.deliver_only_booked` | Only a booked sale can be marked as delivered |
| `sales.delivered_before_booking` | Delivered date cannot be before the booking date |
| `sales.delivery_item_not_in_sale` | This item is not part of this sale |
| `sales.delivery_empty` | Enter a quantity for at least one item |

❌ **404 Not Found** · No such sale · ❌ **422** · Validation failed

---

### DELETE /sales/:id/deliveries/:deliveryId

**Remove a delivery** · 🔒 Bearer token

Deletes one delivery (a mistake). Delivered quantities, delivery amounts and the status are recalculated, so a `delivered` booking goes back to `booked` when something is left again.

**Responses**

✅ **200 OK** · `"Delivery removed"`. `data` is the full sale.

❌ **400 Bad Request** · `sales.cancelled_not_editable` (cancelled sale) · ❌ **404 Not Found** · No such sale or delivery

---

### POST /sales/:id/close

**Close a booking at what was delivered** · 🔒 Bearer token

For a booked sale with at least one delivery, when the rest will not be taken. Items with nothing delivered are removed, partly delivered items are cut to the delivered quantity, totals are recalculated (the bill shrinks) and the sale becomes `delivered`. No request body.

**Responses**

✅ **200 OK** · `"Booking closed with the delivered quantities"`. `data` is the full sale.

❌ **400 Bad Request**

| Message key | Message (en) |
|---|---|
| `sales.close_only_booked` | Only a booked sale can be closed |
| `sales.close_nothing_delivered` | Nothing is delivered yet. Cancel the booking instead |
| `sales.payments_over_total` | Payments (₹{paid}) cannot be more than the total (₹{total}) |

❌ **404 Not Found** · No such sale

---

### POST /sales/:id/cancel

**Cancel a booking** · 🔒 Bearer token

Only `booked` sales without payments.

**Responses**

✅ **200 OK** · Cancelled

```json
{
  "success": true,
  "status_code": 200,
  "message": "Booking cancelled",
  "data": {
    "id": "01a1df19-34fe-762a-a09e-a4ab7dcbfdd8",
    "invoice_no": "INV-000083",
    "type": "booking",
    "status": "cancelled",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": null,
    "subtotal": "58.00",
    "transport_charge": "0.00",
    "discount": "0.00",
    "tax_percent": "0.00",
    "tax_amount": "0.00",
    "total": "58.00",
    "paid_amount": "0.00",
    "due_amount": "58.00",
    "payment_status": "due",
    "notes": null,
    "cancelled_at": "2026-11-15T12:05:35.000Z",
    "created_at": "2026-11-15T12:05:33.000Z",
    "updated_at": "2026-11-15T12:05:35.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df19-3503-7105-8a48-d013f7d3d855",
        "sale_id": "01a1df19-34fe-762a-a09e-a4ab7dcbfdd8",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "10.00",
        "unit_price": "5.80",
        "line_total": "58.00",
        "created_at": "2026-11-15T12:05:33.000Z",
        "updated_at": "2026-11-15T12:05:33.000Z"
      }
    ],
    "payments": [],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    }
  }
}
```

❌ **400 Bad Request** · Booking has payments

```json
{
  "success": false,
  "status_code": 400,
  "message": "This booking has payments. Remove them first (refund), then cancel",
  "data": null
}
```

❌ **400 Bad Request** · `sales.cancel_has_deliveries`: "This booking has deliveries. Remove them first, or close the booking" (a booking with deliveries is closed with [POST /sales/:id/close](#post-salesidclose) instead)

---

### POST /sales/:id/payments

**Add a payment** · 🔒 Bearer token

Returns the updated sale.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `amount` | money | yes | > 0, ≤ due amount |
| `payment_date` | date | no | Default today, ≥ sale date, not future |
| `method` | enum | no | `cash` (default) · `upi` · `bank` · `other` |
| `note` | string \| null | no | max 500 |

**Example request**

```http
POST /api/v1/sales/01a1df18-e50c-7553-94d2-c89f9f1ca36f/payments
Content-Type: application/json

{
  "amount": 5000,
  "payment_date": "2026-11-15",
  "method": "cash",
  "note": "2nd instalment"
}
```

**Responses**

✅ **200 OK** · Payment added

```json
{
  "success": true,
  "status_code": 200,
  "message": "Payment added",
  "data": {
    "id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
    "invoice_no": "INV-000081",
    "type": "instant",
    "status": "delivered",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "34800.00",
    "transport_charge": "1500.00",
    "discount": "0.00",
    "tax_percent": "5.00",
    "tax_amount": "1815.00",
    "total": "38115.00",
    "paid_amount": "15000.00",
    "due_amount": "23115.00",
    "payment_status": "partial",
    "notes": "Quantity increased",
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:13.000Z",
    "updated_at": "2026-11-15T12:05:54.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df19-4cfd-70e6-af45-49ac91d25fe0",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "6000.00",
        "unit_price": "5.80",
        "line_total": "34800.00",
        "created_at": "2026-11-15T12:05:39.000Z",
        "updated_at": "2026-11-15T12:05:39.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-e518-753c-807d-6fd47b11bb70",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "10000.00",
        "payment_date": "2026-11-15",
        "method": "upi",
        "note": "Paid on spot",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      },
      {
        "id": "01a1df19-851b-77a8-a2c4-07ce5e3d75ea",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "5000.00",
        "payment_date": "2026-11-15",
        "method": "cash",
        "note": "2nd instalment",
        "created_at": "2026-11-15T12:05:54.000Z",
        "updated_at": "2026-11-15T12:05:54.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

❌ **400 Bad Request** · More than the due amount

<details><summary>Request body</summary>

```json
{
  "amount": 99999999
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Payment cannot be more than the due amount (₹23115.00)",
  "data": null
}
```

---

### DELETE /sales/:id/payments/:paymentId

**Remove a payment** · 🔒 Bearer token

Returns the updated sale.

**Responses**

✅ **200 OK** · Removed

```json
{
  "success": true,
  "status_code": 200,
  "message": "Payment removed",
  "data": {
    "id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
    "invoice_no": "INV-000081",
    "type": "instant",
    "status": "delivered",
    "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
    "sale_date": "2026-11-15",
    "delivered_date": "2026-11-15",
    "subtotal": "34800.00",
    "transport_charge": "1500.00",
    "discount": "0.00",
    "tax_percent": "5.00",
    "tax_amount": "1815.00",
    "total": "38115.00",
    "paid_amount": "10000.00",
    "due_amount": "28115.00",
    "payment_status": "partial",
    "notes": "Quantity increased",
    "cancelled_at": null,
    "created_at": "2026-11-15T12:05:13.000Z",
    "updated_at": "2026-11-15T12:05:58.000Z",
    "customer": {
      "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
      "name": "Habib Enterprise",
      "phone": "9774425511",
      "address": "Habra"
    },
    "items": [
      {
        "id": "01a1df19-4cfd-70e6-af45-49ac91d25fe0",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "6000.00",
        "unit_price": "5.80",
        "line_total": "34800.00",
        "created_at": "2026-11-15T12:05:39.000Z",
        "updated_at": "2026-11-15T12:05:39.000Z"
      }
    ],
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    },
    "payments": [
      {
        "id": "01a1df18-e518-753c-807d-6fd47b11bb70",
        "sale_id": "01a1df18-e50c-7553-94d2-c89f9f1ca36f",
        "amount": "10000.00",
        "payment_date": "2026-11-15",
        "method": "upi",
        "note": "Paid on spot",
        "created_at": "2026-11-15T12:05:13.000Z",
        "updated_at": "2026-11-15T12:05:13.000Z",
        "created_by": {
          "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
          "name": "Test Owner"
        }
      }
    ]
  }
}
```

---

## 10. Labours

### GET /labours

**List labours** · 🔒 Bearer token

Newest first (since 2026-11-16). Each item includes `present_today` (true / false). `GET /labours/:id` returns the same fields. Labours have no wage fields: wages are paid outside the app.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name or phone |
| `active` | boolean | no | — |

**Example request**

```http
GET /api/v1/labours?page=1&limit=2&active=true
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Labours fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5930-725e-97d9-f628a96c3781",
        "name": "Abdul Karim",
        "phone": "9120837832",
        "address": null,
        "joining_date": "2026-09-01",
        "left_date": null,
        "is_active": true,
        "created_at": "2026-11-15T11:36:13.000Z",
        "updated_at": "2026-11-15T11:36:13.000Z",
        "present_today": false
      },
      {
        "id": "01a1defe-5935-76fe-88cc-53f21f508678",
        "name": "Asit Roy",
        "phone": "9121152019",
        "address": null,
        "joining_date": "2026-09-01",
        "left_date": null,
        "is_active": true,
        "created_at": "2026-11-15T11:36:13.000Z",
        "updated_at": "2026-11-15T11:36:13.000Z",
        "present_today": false
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 12,
    "last_page": 6
  }
}
```

---

### POST /labours

**Add a labour** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars |
| `phone` | string \| null | no | 10 digits |
| `address` | string \| null | no | max 500 |
| `joining_date` | date | no | Default today |

**Example request**

```http
POST /api/v1/labours
Content-Type: application/json

{
  "name": "Motiur Rahaman",
  "phone": "9374425544",
  "address": "Habra",
  "joining_date": "2026-10-01"
}
```

**Responses**

✅ **201 Created** · Created

```json
{
  "success": true,
  "status_code": 201,
  "message": "Labour added successfully",
  "data": {
    "id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "name": "Motiur Rahaman",
    "phone": "9374425544",
    "address": "Habra",
    "joining_date": "2026-10-01",
    "left_date": null,
    "is_active": true,
    "created_at": "2026-11-15T12:06:04.000Z",
    "updated_at": "2026-11-15T12:06:04.000Z",
    "present_today": false
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "name": ""
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "name",
        "message": "The name field is required"
      }
    ]
  }
}
```

---

### GET /labours/:id

**Get a labour** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Labour fetched successfully",
  "data": {
    "id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "name": "Motiur Rahaman",
    "phone": "9374425544",
    "address": "Habra",
    "joining_date": "2026-10-01",
    "left_date": null,
    "is_active": true,
    "created_at": "2026-11-15T12:06:04.000Z",
    "updated_at": "2026-11-15T12:06:04.000Z",
    "present_today": false
  }
}
```

---

### PUT /labours/:id

**Edit a labour** · 🔒 Bearer token

Same body as create.

**Example request**

```http
PUT /api/v1/labours/01a1df19-ad26-700b-92f1-69fa1e6fdcaf
Content-Type: application/json

{
  "name": "Motiur Rahaman",
  "joining_date": "2026-10-01"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Labour updated successfully",
  "data": {
    "id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "name": "Motiur Rahaman",
    "phone": null,
    "address": null,
    "joining_date": "2026-10-01",
    "left_date": null,
    "is_active": true,
    "created_at": "2026-11-15T12:06:04.000Z",
    "updated_at": "2026-11-15T12:06:10.000Z",
    "present_today": false
  }
}
```

---

### PATCH /labours/:id/status

**Activate / deactivate** · 🔒 Bearer token

Deactivating sets `left_date`; the labour disappears from attendance after that date.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `is_active` | boolean | yes | — |
| `left_date` | date | no | When deactivating. Default today, ≥ joining date |

**Example request**

```http
PATCH /api/v1/labours/01a1df19-ad26-700b-92f1-69fa1e6fdcaf/status
Content-Type: application/json

{
  "is_active": false,
  "left_date": "2026-11-15"
}
```

**Responses**

✅ **200 OK** · Deactivated

```json
{
  "success": true,
  "status_code": 200,
  "message": "Labour deactivated",
  "data": {
    "id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "name": "Motiur Rahaman",
    "phone": null,
    "address": null,
    "joining_date": "2026-10-01",
    "left_date": "2026-11-15",
    "is_active": false,
    "created_at": "2026-11-15T12:06:04.000Z",
    "updated_at": "2026-11-15T12:06:12.000Z",
    "present_today": false
  }
}
```

✅ **200 OK** · Activated

<details><summary>Request body</summary>

```json
{
  "is_active": true
}
```

</details>

```json
{
  "success": true,
  "status_code": 200,
  "message": "Labour activated",
  "data": {
    "id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "name": "Motiur Rahaman",
    "phone": null,
    "address": null,
    "joining_date": "2026-10-01",
    "left_date": null,
    "is_active": true,
    "created_at": "2026-11-15T12:06:04.000Z",
    "updated_at": "2026-11-15T12:06:14.000Z",
    "present_today": false
  }
}
```

❌ **400 Bad Request** · Leaving date before joining date

<details><summary>Request body</summary>

```json
{
  "is_active": false,
  "left_date": "2026-09-01"
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Leaving date cannot be before the joining date",
  "data": null
}
```

---

## 11. Attendance

A labour is either **present** (a row is stored for that day) or **absent** (no row). There is no half day and no "not marked" state.

### GET /attendance

**Attendance for a day** · 🔒 Bearer token

The labours employed on that date, **20 a page** by name (since 2026-11-16), each with `present`. `summary` (total · present · absent) counts **every** labour of the day, not only the page or the search. The answer also has `page`, `limit`, `total` (labours matching the search) and `last_page`.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `date` | date | no | Default today, not future |
| `page` | integer | no | Send it to get pages (the app does). Without it: every labour of the day (apps before 1.1.2) |
| `limit` | integer | no | Default 20, max 100 |
| `search` | string | no | Part of the labour's name |

**Example request**

```http
GET /api/v1/attendance?date=2026-11-07
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Attendance fetched successfully",
  "data": {
    "date": "2026-11-07",
    "summary": {
      "total": 13,
      "present": 12,
      "absent": 1
    },
    "items": [
      {
        "labour_id": "01a1defe-5930-725e-97d9-f628a96c3781",
        "name": "Abdul Karim",
        "present": true
      },
      {
        "labour_id": "01a1defe-5935-76fe-88cc-53f21f508678",
        "name": "Asit Roy",
        "present": true
      }
    ],
    "page": 1,
    "limit": 20,
    "total": 13,
    "last_page": 1
  }
}
```

---

### PUT /attendance

**Save attendance** · 🔒 Bearer token

Sets the given labours for one day; labours not in `records` are not touched. `present: true` stores a row for that day (an existing row is kept); `present: false` removes the row. The app sends one labour each time a switch is turned.

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `date` | date | yes | Not future |
| `records` | array | yes | max 500 |
| `records[].labour_id` | uuid | yes | Must be employed on that date |
| `records[].present` | boolean | yes | `true` = present · `false` = absent |

**Example request**

```http
PUT /api/v1/attendance
Content-Type: application/json

{
  "date": "2026-11-07",
  "records": [
    {
      "labour_id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
      "present": true
    },
    {
      "labour_id": "01a1defe-5930-725e-97d9-f628a96c3781",
      "present": false
    }
  ]
}
```

**Responses**

✅ **200 OK** · Saved. With `"rows": "saved"` in the body (or `?rows=saved`; the app since 1.1.2): **only the saved labours' rows** and the whole day's `summary`, merged into the page shown. Without it (older apps): every labour of the day, like before

```json
{
  "success": true,
  "status_code": 200,
  "message": "Attendance saved for 2026-11-07",
  "data": {
    "date": "2026-11-07",
    "summary": {
      "total": 13,
      "present": 12,
      "absent": 1
    },
    "items": [
      {
        "labour_id": "01a1defe-5930-725e-97d9-f628a96c3781",
        "name": "Abdul Karim",
        "present": false
      },
      {
        "labour_id": "01a1defe-5935-76fe-88cc-53f21f508678",
        "name": "Asit Roy",
        "present": true
      }
    ]
  }
}
```

❌ **422 Validation failed** · Future date

<details><summary>Request body</summary>

```json
{
  "date": "2099-01-01",
  "records": []
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "date",
        "message": "The date field cannot be a future date"
      }
    ]
  }
}
```

❌ **400 Bad Request** · Labour not employed on that date

<details><summary>Request body</summary>

```json
{
  "date": "2026-09-01",
  "records": [
    {
      "labour_id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
      "present": true
    }
  ]
}
```

</details>

```json
{
  "success": false,
  "status_code": 400,
  "message": "Labour(s) 01a1df19-ad26-700b-92f1-69fa1e6fdcaf were not employed on 2026-09-01",
  "data": null
}
```

---

### GET /labours/:id/attendance

**A labour's month calendar** · 🔒 Bearer token

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `month` | YYYY-MM | no | Default current month |

**Example request**

```http
GET /api/v1/labours/01a1df19-ad26-700b-92f1-69fa1e6fdcaf/attendance?month=2026-11
```

**Responses**

✅ **200 OK** · Success (days shortened here)

```json
{
  "success": true,
  "status_code": 200,
  "message": "Attendance fetched successfully",
  "data": {
    "labour_id": "01a1df19-ad26-700b-92f1-69fa1e6fdcaf",
    "month": "2026-11",
    "days": [
      {
        "date": "2026-11-01",
        "present": false
      },
      {
        "date": "2026-11-02",
        "present": false
      }
    ],
    "summary": {
      "present": 1,
      "absent": 14
    }
  }
}
```

---

## 12. Expenses

The category is **free text** stored on the expense (for example "Labour Tiffin"). There is no category table and no category id.

### GET /expenses

**List expenses** · 🔒 Bearer token

Newest first by creation time (`created_at desc, id desc`; since 2026-11-29, was by expense date), plus `period_total` for the filtered range (all pages).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `from` | date | no | — |
| `to` | date | no | — |
| `category` | string | no | Category name |
| `search` | string | no | Note or category |

**Example request**

```http
GET /api/v1/expenses?from=2026-11-01&to=2026-11-30&category=Labour%20Tiffin&page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Expenses fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1defe-5bfd-743c-999c-27aba66ef0cd",
        "expense_date": "2026-11-15",
        "category": "Labour Tiffin",
        "amount": "1350.00",
        "note": "Tea and snacks",
        "created_at": "2026-11-15T11:36:14.000Z",
        "updated_at": "2026-11-15T11:36:14.000Z",
        "created_by": null
      },
      {
        "id": "01a1defe-5c14-76b3-89d0-af398e7b17a9",
        "expense_date": "2026-11-05",
        "category": "Labour Tiffin",
        "amount": "850.00",
        "note": "Tiffin for labours",
        "created_at": "2026-11-15T11:36:14.000Z",
        "updated_at": "2026-11-15T11:36:14.000Z",
        "created_by": null
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 3,
    "last_page": 2,
    "period_total": "2700.00"
  }
}
```

---

### POST /expenses

**Add an expense** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `category` | string | yes | 1–60 chars, any text; extra spaces are removed |
| `expense_date` | date | no | Default today, not future |
| `amount` | money | yes | > 0 |
| `note` | string \| null | no | max 500 |

**Example request**

```http
POST /api/v1/expenses
Content-Type: application/json

{
  "category": "Gate Pass",
  "expense_date": "2026-11-15",
  "amount": 850,
  "note": "Truck entry fee"
}
```

**Responses**

✅ **201 Created** · Created

```json
{
  "success": true,
  "status_code": 201,
  "message": "Expense added",
  "data": {
    "id": "01a1df1a-4460-753c-9266-3fa5f40644ff",
    "expense_date": "2026-11-15",
    "category": "Gate Pass",
    "amount": "850.00",
    "note": "Truck entry fee",
    "created_at": "2026-11-15T12:06:43.000Z",
    "updated_at": "2026-11-15T12:06:43.000Z",
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    }
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "category": "",
  "amount": 0,
  "expense_date": "2099-01-01"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "category",
        "message": "The category field is required"
      },
      {
        "field": "expense_date",
        "message": "The expense date field cannot be a future date"
      },
      {
        "field": "amount",
        "message": "The amount field must be at least 0.01"
      }
    ]
  }
}
```

---

### GET /expenses/:id

**Get an expense** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Expense fetched successfully",
  "data": {
    "id": "01a1df1a-4460-753c-9266-3fa5f40644ff",
    "expense_date": "2026-11-15",
    "category": "Gate Pass",
    "amount": "850.00",
    "note": "Truck entry fee",
    "created_at": "2026-11-15T12:06:43.000Z",
    "updated_at": "2026-11-15T12:06:43.000Z",
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    }
  }
}
```

---

### PUT /expenses/:id

**Edit an expense** · 🔒 Bearer token

Same body as create (`expense_date` keeps its value when omitted).

**Example request**

```http
PUT /api/v1/expenses/01a1df1a-4460-753c-9266-3fa5f40644ff
Content-Type: application/json

{
  "category": "Gate Pass",
  "amount": 900,
  "note": "Truck entry fee + tea"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Expense updated",
  "data": {
    "id": "01a1df1a-4460-753c-9266-3fa5f40644ff",
    "expense_date": "2026-11-15",
    "category": "Gate Pass",
    "amount": "900.00",
    "note": "Truck entry fee + tea",
    "created_at": "2026-11-15T12:06:43.000Z",
    "updated_at": "2026-11-15T12:06:49.000Z",
    "created_by": {
      "id": "01a1defe-60f9-74db-b3fc-2b5069c38edb",
      "name": "Test Owner"
    }
  }
}
```

---

### DELETE /expenses/:id

**Delete an expense** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Deleted

```json
{
  "success": true,
  "status_code": 200,
  "message": "Expense deleted",
  "data": null
}
```

---

### GET /expense-categories

**Category suggestions** · 🔒 Bearer token

A plain list of names for the suggestion chips in the expense form: categories used before, then the default names. Not paginated. There are no endpoints to add or edit categories.

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Categories fetched successfully",
  "data": [
    "Others",
    "Electricity Bill"
  ]
}
```

---

## 13. Suppliers, raw materials & purchases

A purchase is like a sale in the other direction. The factory buys raw materials from a supplier and pays now, later, or in parts. There are no bookings, deliveries, cancel, stock or units. Tables and the calculation are in 05-Backend-Schema §3.17–3.21, §4.4–4.5 and §5.11. Net profit is sales − purchases − expenses (§14).

> The examples in this section are built from the models and validators. They were not captured from a running API like the other sections.

**Rules**

- Every purchase has one supplier. Send `supplier_id`, or `new_supplier` to create the supplier in the same request.
- Each item is a raw material, a quantity (max 2 decimals) and a unit price. The unit price defaults to the raw material's `default_price`.
- `subtotal` = Σ quantity × unit price. `tax_amount` = (subtotal + transport − discount) × tax % ÷ 100. `total` = subtotal + transport − discount + tax.
- `paid_amount` = sum of the payments. `due_amount` = total − paid. `payment_status` is `paid` (due 0), `partial` (some paid) or `due` (nothing paid).
- `purchase_no` comes from `factory_settings.purchase_prefix` and `last_purchase_no`, for example `PUR-0042`.
- A payment cannot be more than the due amount, and cannot be dated before the purchase date. An edit cannot bring the total below the amount already paid, or move the purchase date after the first payment.
- Deleting a purchase is a soft delete. Its payments go with it.
- A supplier or raw material that is used in purchases cannot be deleted (409). Deactivate it instead.
- Lists are newest first by creation time (`created_at desc, id desc`, since 2026-11-29). The one exception is `GET /suppliers?has_due=true`, which is highest due first.

**Business errors** (❌ **400 Bad Request**)

| Message key | Message (en) |
|---|---|
| `purchases.select_supplier` | Select a supplier or add a new one |
| `purchases.discount_too_big` | Discount cannot be more than subtotal + transport charge |
| `purchases.payment_over_due` | Payment cannot be more than the due amount (₹{due}) |
| `purchases.payment_before_purchase` | Payment date cannot be before the purchase date |
| `purchases.date_after_payment` | Purchase date cannot be after the first payment |
| `purchases.payments_over_total` | Payments (₹{paid}) cannot be more than the total (₹{total}) |

### GET /suppliers

**List suppliers** · 🔒 Bearer token

Each supplier has its purchase totals (`total_purchases`, `total_paid`, `total_due`, `purchases_count`).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name or phone, max 100 |
| `has_due` | boolean | no | `true`: only suppliers with a due, highest due first |
| `active` | boolean | no | Filter by status |

**Example request**

```http
GET /api/v1/suppliers?has_due=true&page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Suppliers fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
        "name": "Maa Tara Cement Agency",
        "phone": "9832012345",
        "address": "Durgapur",
        "notes": null,
        "is_active": true,
        "created_by": "01a1defe-5b00-7000-8000-000000000001",
        "created_at": "2026-11-20T09:12:40.000Z",
        "updated_at": "2026-11-20T09:12:40.000Z",
        "total_purchases": "58200.00",
        "total_paid": "30000.00",
        "total_due": "28200.00",
        "purchases_count": 3
      },
      {
        "id": "01a1e2c4-8a22-7c3d-8e44-5b6c7d8e9f02",
        "name": "Bose Stone Chips",
        "phone": null,
        "address": null,
        "notes": null,
        "is_active": true,
        "created_by": "01a1defe-5b00-7000-8000-000000000001",
        "created_at": "2026-11-18T07:40:05.000Z",
        "updated_at": "2026-11-18T07:40:05.000Z",
        "total_purchases": "12400.00",
        "total_paid": "0.00",
        "total_due": "12400.00",
        "purchases_count": 1
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 2,
    "last_page": 1
  }
}
```

---

### POST /suppliers

**Add a supplier** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars |
| `phone` | string \| null | no | 10 digits, starts with 6–9; unique when given |
| `address` | string \| null | no | max 500 |
| `notes` | string \| null | no | max 1000 |

**Example request**

```http
POST /api/v1/suppliers
Content-Type: application/json

{
  "name": "Maa Tara Cement Agency",
  "phone": "9832012345",
  "address": "Durgapur"
}
```

**Responses**

✅ **201 Created** · `"Supplier created successfully"`. `data` is the supplier, in the same shape as a list item (totals `0.00`, `purchases_count` 0).

❌ **400 Bad Request** · `suppliers.phone_taken`: "This phone belongs to {name}" · ❌ **422** · Validation failed

---

### GET /suppliers/:id

**Get a supplier** · 🔒 Bearer token

✅ **200 OK** · `"Supplier fetched successfully"`. `data` is the supplier with its totals.

❌ **404 Not Found** · No such supplier

---

### PUT /suppliers/:id

**Edit a supplier** · 🔒 Bearer token

Same body as `POST /suppliers`.

✅ **200 OK** · `"Supplier updated successfully"`. `data` is the supplier.

❌ **400 Bad Request** · `suppliers.phone_taken` · ❌ **404 Not Found** · ❌ **422** · Validation failed

---

### PATCH /suppliers/:id/status

**Activate or deactivate a supplier** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `is_active` | boolean | yes | — |

✅ **200 OK** · `"Supplier activated"` or `"Supplier deactivated"`. `data` is the supplier.

---

### DELETE /suppliers/:id

**Delete a supplier** · 🔒 Bearer token

✅ **200 OK** · `"Supplier deleted successfully"`, `data: null`

❌ **409 Conflict** · Has purchases

```json
{
  "success": false,
  "status_code": 409,
  "message": "Supplier has purchases. Deactivate them instead",
  "data": null
}
```

---

### GET /suppliers/:id/purchases

**A supplier's purchases** · 🔒 Bearer token

Takes `page` and `limit`. Newest first. Items have the same shape as `GET /purchases`, but there is no `summary`.

✅ **200 OK** · `"Supplier purchases fetched successfully"` · ❌ **404 Not Found** · No such supplier

---

### GET /raw-materials

**List raw materials** · 🔒 Bearer token

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Name, max 100 |
| `active` | boolean | no | Filter by status |

**Example request**

```http
GET /api/v1/raw-materials?active=true&page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Raw materials fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1e2c5-1b33-7d4e-9f55-6c7d8e9f0a13",
        "name": "Cement (bag)",
        "default_price": "1450.00",
        "is_active": true,
        "created_at": "2026-11-20T09:10:02.000Z",
        "updated_at": "2026-11-20T09:10:02.000Z"
      },
      {
        "id": "01a1e2c5-0c11-7a2b-8d33-4a5b6c7d8e24",
        "name": "Fly ash (ton)",
        "default_price": "900.00",
        "is_active": true,
        "created_at": "2026-11-18T07:35:44.000Z",
        "updated_at": "2026-11-18T07:35:44.000Z"
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 4,
    "last_page": 2
  }
}
```

---

### POST /raw-materials

**Add a raw material** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `name` | string | yes | 1–100 chars, unique |
| `default_price` | money | yes | ≥ 0. Fills the unit price on a new purchase item |

**Example request**

```http
POST /api/v1/raw-materials
Content-Type: application/json

{
  "name": "Cement (bag)",
  "default_price": "1450"
}
```

✅ **201 Created** · `"Raw material created successfully"`. `data` is the raw material.

❌ **422** · Validation failed (for example the name is taken)

---

### GET /raw-materials/:id

**Get a raw material** · 🔒 Bearer token

✅ **200 OK** · `"Raw material fetched successfully"` · ❌ **404 Not Found**

---

### PUT /raw-materials/:id

**Edit a raw material** · 🔒 Bearer token

Same body as `POST /raw-materials`. Changing `default_price` does not change old purchases.

✅ **200 OK** · `"Raw material updated successfully"` · ❌ **404 Not Found** · ❌ **422** · Validation failed

---

### PATCH /raw-materials/:id/status

**Activate or deactivate a raw material** · 🔒 Bearer token

Body `{ "is_active": true }`. ✅ **200 OK** · `"Raw material activated"` or `"Raw material deactivated"`

---

### DELETE /raw-materials/:id

**Delete a raw material** · 🔒 Bearer token

✅ **200 OK** · `"Raw material deleted successfully"`, `data: null`

❌ **409 Conflict** · Used in purchases

```json
{
  "success": false,
  "status_code": 409,
  "message": "Raw material is used in purchases. Deactivate it instead",
  "data": null
}
```

---

### GET /purchases

**List purchases** · 🔒 Bearer token

Newest first (`created_at desc, id desc`), plus a `summary` of total, paid and due for the filtered list (all pages).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |
| `search` | string | no | Purchase number, or supplier name or phone |
| `supplier_id` | uuid | no | — |
| `payment_status` | string | no | `paid` · `partial` · `due` · `unpaid` (= partial or due) |
| `from` | date | no | Purchase date from |
| `to` | date | no | Purchase date to |

**Example request**

```http
GET /api/v1/purchases?payment_status=unpaid&page=1&limit=1
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Purchases fetched successfully",
  "data": {
    "items": [
      {
        "id": "01a1e2c6-3d44-7e5f-8a66-7d8e9f0a1b35",
        "purchase_no": "PUR-0042",
        "supplier_id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
        "purchase_date": "2026-11-28",
        "subtotal": "17400.00",
        "transport_charge": "800.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "18200.00",
        "paid_amount": "10000.00",
        "due_amount": "8200.00",
        "payment_status": "partial",
        "notes": "Challan 4471",
        "created_by": "01a1defe-5b00-7000-8000-000000000001",
        "created_at": "2026-11-28T10:05:12.000Z",
        "updated_at": "2026-11-28T10:05:12.000Z",
        "supplier": {
          "id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
          "name": "Maa Tara Cement Agency",
          "phone": "9832012345"
        }
      }
    ],
    "page": 1,
    "limit": 1,
    "total": 4,
    "last_page": 4,
    "summary": {
      "total": "70600.00",
      "paid": "30000.00",
      "due": "40600.00"
    }
  }
}
```

---

### POST /purchases

**Save a purchase** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `supplier_id` | uuid | one of the two | An existing supplier |
| `new_supplier` | object | one of the two | `{name, phone?, address?}`, same rules as `POST /suppliers`. Created with the purchase |
| `purchase_date` | date | no | Default today, not future |
| `items` | array | yes | 1–50 items |
| `items[].raw_material_id` | uuid | yes | Must exist |
| `items[].quantity` | number | yes | 0.01–9999999999.99, max 2 decimals |
| `items[].unit_price` | money | no | Default: the raw material's `default_price` |
| `transport_charge` | money | no | Default `0` |
| `discount` | money | no | Default `0`; not more than subtotal + transport |
| `tax_percent` | number | no | 0–100, max 2 decimals, default `0` |
| `notes` | string \| null | no | max 1000 |
| `payment` | object | no | Money paid now: `{amount > 0, method?, note?}`. `method` is `cash` · `upi` · `bank` · `other`; `note` max 500. Dated on the purchase date |

**Example request**

```http
POST /api/v1/purchases
Content-Type: application/json

{
  "supplier_id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
  "purchase_date": "2026-11-28",
  "items": [
    { "raw_material_id": "01a1e2c5-1b33-7d4e-9f55-6c7d8e9f0a13", "quantity": "12", "unit_price": "1450" }
  ],
  "transport_charge": "800",
  "discount": "0",
  "tax_percent": "0",
  "notes": "Challan 4471",
  "payment": { "amount": "10000", "method": "cash" }
}
```

**Responses**

✅ **201 Created** · `"Purchase saved successfully"`. `data` is the full purchase (see `GET /purchases/:id`).

❌ **400 Bad Request** · `purchases.select_supplier`, `purchases.discount_too_big`, `purchases.payment_over_due`, `suppliers.phone_taken` (new supplier) · ❌ **422** · Validation failed

---

### GET /purchases/:id

**Get a purchase** · 🔒 Bearer token

The purchase with its supplier, items and payments. Payments are newest first by payment date.

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Purchase fetched successfully",
  "data": {
    "id": "01a1e2c6-3d44-7e5f-8a66-7d8e9f0a1b35",
    "purchase_no": "PUR-0042",
    "supplier_id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
    "purchase_date": "2026-11-28",
    "subtotal": "17400.00",
    "transport_charge": "800.00",
    "discount": "0.00",
    "tax_percent": "0.00",
    "tax_amount": "0.00",
    "total": "18200.00",
    "paid_amount": "10000.00",
    "due_amount": "8200.00",
    "payment_status": "partial",
    "notes": "Challan 4471",
    "created_at": "2026-11-28T10:05:12.000Z",
    "updated_at": "2026-11-28T10:05:12.000Z",
    "supplier": {
      "id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
      "name": "Maa Tara Cement Agency",
      "phone": "9832012345",
      "address": "Durgapur"
    },
    "items": [
      {
        "id": "01a1e2c6-3d50-7a11-9b22-8e9f0a1b2c46",
        "purchase_id": "01a1e2c6-3d44-7e5f-8a66-7d8e9f0a1b35",
        "raw_material_id": "01a1e2c5-1b33-7d4e-9f55-6c7d8e9f0a13",
        "raw_material_name": "Cement (bag)",
        "quantity": "12.00",
        "unit_price": "1450.00",
        "line_total": "17400.00",
        "created_at": "2026-11-28T10:05:12.000Z",
        "updated_at": "2026-11-28T10:05:12.000Z"
      }
    ],
    "payments": [
      {
        "id": "01a1e2c6-3d58-7c33-8d44-9f0a1b2c3d57",
        "purchase_id": "01a1e2c6-3d44-7e5f-8a66-7d8e9f0a1b35",
        "payment_date": "2026-11-28",
        "amount": "10000.00",
        "method": "cash",
        "note": null,
        "created_by": { "id": "01a1defe-5b00-7000-8000-000000000001", "name": "Owner" },
        "created_at": "2026-11-28T10:05:12.000Z",
        "updated_at": "2026-11-28T10:05:12.000Z"
      }
    ],
    "created_by": { "id": "01a1defe-5b00-7000-8000-000000000001", "name": "Owner" }
  }
}
```

❌ **404 Not Found** · No such purchase (or deleted)

---

### PUT /purchases/:id

**Edit a purchase** · 🔒 Bearer token

Same body as `POST /purchases` without `payment`. The items are replaced and the totals are recalculated. Payments stay.

✅ **200 OK** · `"Purchase updated successfully"`. `data` is the full purchase.

❌ **400 Bad Request** · `purchases.payments_over_total`, `purchases.date_after_payment`, `purchases.discount_too_big`, `purchases.select_supplier` · ❌ **404 Not Found** · ❌ **422** · Validation failed

---

### DELETE /purchases/:id

**Delete a purchase** · 🔒 Bearer token

Soft delete. The purchase leaves every list, total and report.

✅ **200 OK** · `"Purchase deleted successfully"`, `data: null` · ❌ **404 Not Found**

---

### POST /purchases/:id/payments

**Add a payment** · 🔒 Bearer token

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `amount` | money | yes | > 0, not more than the due |
| `payment_date` | date | no | Default today; not future, not before the purchase date |
| `method` | string | no | `cash` · `upi` · `bank` · `other` |
| `note` | string \| null | no | max 500 |

**Example request**

```http
POST /api/v1/purchases/01a1e2c6-3d44-7e5f-8a66-7d8e9f0a1b35/payments
Content-Type: application/json

{
  "amount": "8200",
  "payment_date": "2026-11-29",
  "method": "upi"
}
```

**Responses**

✅ **201 Created** · `"Payment added"`. `data` is the full purchase with the new paid, due and status.

❌ **400 Bad Request** · `purchases.payment_over_due` · `purchases.payment_before_purchase` · ❌ **404 Not Found** · ❌ **422** · Validation failed

```json
{
  "success": false,
  "status_code": 400,
  "message": "Payment cannot be more than the due amount (₹8200.00)",
  "data": null
}
```

---

### DELETE /purchases/:id/payments/:paymentId

**Remove a payment** · 🔒 Bearer token

Deletes one payment (a mistake). Paid, due and status are recalculated.

✅ **200 OK** · `"Payment removed"`. `data` is the full purchase. · ❌ **404 Not Found** · No such purchase or payment

---


## 14. Dashboard & reports

> Net profit subtracts purchases (`purchases` in totals and monthly rows); the dashboard has `month_purchases` and `supplier_due`. Purchases are in [§13](#13-suppliers-raw-materials--purchases); the calculation is in 05-Backend-Schema §4.2.

Sales count on the **delivered date**; collections on the **payment date**. `from`/`to` default to the 1st of the current month → today. **Net profit** = sales with tax − expenses (no wages since API v1.8). The app shows only the net profit report; the other report endpoints stay for API use.

### GET /dashboard

**Dashboard** · 🔒 Bearer token

Every home-screen number in one call. `total_due` counts delivered sales and open bookings (like the customer list). `recent_sales` = last 5 sales. There is no profit figure.

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Dashboard fetched successfully",
  "data": {
    "date": "2026-11-15",
    "today_sales": {
      "amount": "69315.00",
      "count": 3
    },
    "total_due": "643831.00",
    "deliveries_today": 0,
    "present_today": 0,
    "labours_total": 13,
    "month_expenses": "23250.00",
    "recent_sales": [
      {
        "id": "01a1df19-34fe-762a-a09e-a4ab7dcbfdd8",
        "invoice_no": "INV-000083",
        "type": "booking",
        "status": "cancelled",
        "customer_id": "01a1df18-7550-7746-ba51-d5c531502c1f",
        "sale_date": "2026-11-15",
        "delivered_date": null,
        "subtotal": "58.00",
        "transport_charge": "0.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "58.00",
        "paid_amount": "0.00",
        "due_amount": "58.00",
        "payment_status": "due",
        "notes": null,
        "cancelled_at": "2026-11-15T12:05:35.000Z",
        "created_at": "2026-11-15T12:05:33.000Z",
        "updated_at": "2026-11-15T12:05:35.000Z",
        "customer": {
          "id": "01a1df18-7550-7746-ba51-d5c531502c1f",
          "name": "Habib Enterprise",
          "phone": "9774425511"
        }
      },
      {
        "id": "01a1df18-ed21-7054-8fcc-d3e503f72e1a",
        "invoice_no": "INV-000082",
        "type": "booking",
        "status": "delivered",
        "customer_id": "01a1df18-ed20-719a-beee-64a131e58088",
        "sale_date": "2026-11-15",
        "delivered_date": "2026-11-15",
        "subtotal": "17400.00",
        "transport_charge": "0.00",
        "discount": "0.00",
        "tax_percent": "0.00",
        "tax_amount": "0.00",
        "total": "17400.00",
        "paid_amount": "5000.00",
        "due_amount": "12400.00",
        "payment_status": "partial",
        "notes": null,
        "cancelled_at": null,
        "created_at": "2026-11-15T12:05:15.000Z",
        "updated_at": "2026-11-15T12:05:49.000Z",
        "customer": {
          "id": "01a1df18-ed20-719a-beee-64a131e58088",
          "name": "Salam Construction",
          "phone": "9874425522"
        }
      }
    ]
  }
}
```

---

### GET /reports/sales

**Sales report** · 🔒 Bearer token

Number of sales and amount, by product and by day. `by_product` counts the quantity delivered in the period (instant sales by their delivered date, bookings by each delivery), amounts before tax, highest amount first. The app's Reports screen shows it as "Product sales".

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `from` | date | no | — |
| `to` | date | no | ≥ from |

**Example request**

```http
GET /api/v1/reports/sales?from=2026-11-01&to=2026-11-15
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Sales report fetched successfully",
  "data": {
    "from": "2026-11-01",
    "to": "2026-11-15",
    "count": 18,
    "amount": "503111.00",
    "by_product": [
      {
        "product_id": "01a1defe-5549-7161-b1b0-d881f3dcc27f",
        "product_name": "Fly Ash Brick 9×4×2.5",
        "quantity": "48000.00",
        "amount": "278400.00"
      },
      {
        "product_id": "01a1defe-5547-7071-9a01-8b1d05a53958",
        "product_name": "Fly Ash Brick 9×4×3",
        "quantity": "17000.00",
        "amount": "110500.00"
      }
    ],
    "daily": [
      {
        "date": "2026-11-01",
        "amount": "110346.00"
      },
      {
        "date": "2026-11-05",
        "amount": "16038.00"
      }
    ]
  }
}
```

❌ **422 Validation failed** · from after to (same for every range report)

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "from",
        "message": "From date must be on or before the to date"
      }
    ]
  }
}
```

---

### GET /reports/dues

**Dues report** · 🔒 Bearer token

Customers with dues on delivered sales and open bookings, highest first, plus `grand_total`.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |

**Example request**

```http
GET /api/v1/reports/dues?page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Dues report fetched successfully",
  "data": {
    "items": [
      {
        "customer_id": "01a1defe-557a-70bb-8ca6-9e59a8ddd1e5",
        "name": "Bikash Ghosh Traders",
        "phone": "9830221732",
        "total_due": "64965.00",
        "oldest_due_date": "2026-10-16",
        "sales_count": 2
      },
      {
        "customer_id": "01a1defe-5553-73ad-aeb2-6c45b1c8b9e7",
        "name": "Sujit Sheikh",
        "phone": "9830023757",
        "total_due": "59584.00",
        "oldest_due_date": "2026-09-23",
        "sales_count": 1
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 25,
    "last_page": 13,
    "grand_total": "643831.00"
  }
}
```

---

### GET /reports/expenses

**Expense report** · 🔒 Bearer token

Total and a breakdown by category name.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `from` | date | no | — |
| `to` | date | no | ≥ from |

**Example request**

```http
GET /api/v1/reports/expenses?from=2026-11-01&to=2026-11-15
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Expense report fetched successfully",
  "data": {
    "from": "2026-11-01",
    "to": "2026-11-15",
    "total": "23250.00",
    "by_category": [
      {
        "name": "Others",
        "amount": "6700.00",
        "percent": 28.8
      },
      {
        "name": "Electricity Bill",
        "amount": "6350.00",
        "percent": 27.3
      }
    ]
  }
}
```

---

### GET /reports/net-profit

**Net profit report** · 🔒 Bearer token

`net_profit = sales (with tax) − expenses` for the range, plus a `monthly` series. `sales` = sales with tax (an instant sale on its sale date, a booking on each delivery's date). Labour wages are paid outside the app and are not part of this report (since API v1.8). The app's Reports screen shows only this report.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `from` | date | no | — |
| `to` | date | no | ≥ from |

**Example request**

```http
GET /api/v1/reports/net-profit?from=2026-10-01&to=2026-11-15
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Net profit report fetched successfully",
  "data": {
    "from": "2026-10-01",
    "to": "2026-11-15",
    "sales": "1662240.00",
    "expenses": "60250.00",
    "net_profit": "1601990.00",
    "monthly": [
      {
        "month": "2026-10",
        "sales": "1160944.00",
        "expenses": "37000.00",
        "net_profit": "1123944.00"
      },
      {
        "month": "2026-11",
        "sales": "501296.00",
        "expenses": "23250.00",
        "net_profit": "478046.00"
      }
    ]
  }
}
```

---

### GET /reports/collections

**Collection report** · 🔒 Bearer token

Money received from customers.

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `from` | date | no | — |
| `to` | date | no | ≥ from |

**Example request**

```http
GET /api/v1/reports/collections?from=2026-11-01&to=2026-11-15
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Collection report fetched successfully",
  "data": {
    "from": "2026-11-01",
    "to": "2026-11-15",
    "total": "360533.00",
    "by_method": [
      {
        "method": "cash",
        "amount": "215081.00"
      },
      {
        "method": "bank",
        "amount": "104078.00"
      }
    ],
    "daily": [
      {
        "date": "2026-11-01",
        "amount": "76821.00"
      },
      {
        "date": "2026-11-03",
        "amount": "15598.00"
      }
    ]
  }
}
```

---

### GET /reports/supplier-dues

**Supplier dues report** · 🔒 Bearer token

Money the factory still owes, one row per supplier, highest due first. Only purchases that are not deleted and have a due count. `grand_total` is the due of all suppliers (all pages).

**Query parameters**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `page` | integer | no | ≥ 1, default `1` |
| `limit` | integer | no | 1–100, default `20` |

**Example request**

```http
GET /api/v1/reports/supplier-dues?page=1&limit=2
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Supplier dues report fetched successfully",
  "data": {
    "items": [
      {
        "supplier_id": "01a1e2c4-7f10-7b2a-9c11-3f4e5a6b7c81",
        "name": "Maa Tara Cement Agency",
        "phone": "9832012345",
        "total_due": "28200.00",
        "oldest_due_date": "2026-11-20",
        "purchases_count": 2
      },
      {
        "supplier_id": "01a1e2c4-8a22-7c3d-8e44-5b6c7d8e9f02",
        "name": "Bose Stone Chips",
        "phone": null,
        "total_due": "12400.00",
        "oldest_due_date": "2026-11-18",
        "purchases_count": 1
      }
    ],
    "page": 1,
    "limit": 2,
    "total": 2,
    "last_page": 1,
    "grand_total": "40600.00"
  }
}
```

---


## 15. Settings

### GET /settings/factory

**Factory profile** · 🔒 Bearer token

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Factory profile fetched successfully",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "factory_name": "Maa Tara Fly Ash Bricks",
    "owner_name": "Rahim Sheikh",
    "phone": "9833333333",
    "email": "maatara@test.com",
    "address": "Barasat, WB",
    "gst_number": "19ABCDE1234F1Z5",
    "invoice_prefix": "INV-",
    "updated_by": "019a6b2c-1001-7001-8001-000000000001",
    "created_at": "2026-11-08T14:18:10.000Z",
    "updated_at": "2026-11-08T14:21:40.000Z"
  }
}
```

---

### PUT /settings/factory

**Edit factory profile** · 🔒 Bearer token

The invoice prefix applies to new sales only. The logo is a static asset in the app (no upload).

**Request body**

| Field | Type | Required | Rules / notes |
|---|---|---|---|
| `factory_name` | string | yes | 1–150 chars |
| `owner_name` | string \| null | no | — |
| `phone` | string \| null | no | 10 digits |
| `email` | string \| null | no | — |
| `address` | string \| null | no | max 500 |
| `gst_number` | string \| null | no | GSTIN, 15 chars: 2-digit state code + PAN + entity + `Z` + check (`19ABCDE1234F1Z5`), upper-cased. Empty / null / left out clears it. Wrong format → 422 "Enter a valid 15-character GSTIN…" |
| `invoice_prefix` | string | no | 1–10 chars: A–Z, 0–9, `-` (upper-cased) |

**Example request**

```http
PUT /api/v1/settings/factory
Content-Type: application/json

{
  "factory_name": "Maa Tara Fly Ash Bricks",
  "owner_name": "Rahim Sheikh",
  "phone": "9833333333",
  "email": "maatara@test.com",
  "address": "Barasat, WB",
  "gst_number": "19ABCDE1234F1Z5",
  "invoice_prefix": "INV-"
}
```

**Responses**

✅ **200 OK** · Success

```json
{
  "success": true,
  "status_code": 200,
  "message": "Factory profile updated",
  "data": {
    "id": "019a6b2c-1001-7001-8001-000000000001",
    "factory_name": "Maa Tara Fly Ash Bricks",
    "owner_name": "Rahim Sheikh",
    "phone": "9833333333",
    "email": "maatara@test.com",
    "address": "Barasat, WB",
    "invoice_prefix": "INV-",
    "updated_by": "019a6b2c-1001-7001-8001-000000000001",
    "created_at": "2026-11-08T14:18:10.000Z",
    "updated_at": "2026-11-08T14:21:40.000Z"
  }
}
```

❌ **422 Validation failed** · Validation errors

<details><summary>Request body</summary>

```json
{
  "factory_name": "",
  "invoice_prefix": "INVOICE-2026"
}
```

</details>

```json
{
  "success": false,
  "status_code": 422,
  "message": "Validation failed",
  "data": {
    "errors": [
      {
        "field": "factory_name",
        "message": "The factory name field is required"
      },
      {
        "field": "invoice_prefix",
        "message": "The invoice prefix field format is invalid"
      }
    ]
  }
}
```

---

