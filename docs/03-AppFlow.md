# 03 · App Flow: FlyAsh

| | |
|---|---|
| **Document** | App flow, navigation and screen-by-screen behaviour |
| **Version** | 1.0 |
| **Date** | 2026-11-08 |
| **Related docs** | 01-PRD (features) · 02-TRD (API) · 04-UI-UX (visuals) · 05-Backend-Schema (data) |

---

## 1. App Launch

```mermaid
flowchart TD
    A[App opens: Android launch screen, logo on the app background] --> B[Splash: load theme, language, token]
    B --> C{GET /app/version}
    C -- force_update --> U[Update Required screen]
    C -- network error --> D
    C -- ok / optional update --> D{Token saved?}
    D -- no --> L[Login]
    D -- yes --> E{GET /auth/me}
    E -- 200 --> H[Home / Dashboard]
    E -- 401 --> X[Clear token] --> L
    E -- network error --> N[Home with 'No internet' state + Retry]
    H --> O{Optional update pending?}
    O -- yes --> P[Update dialog: Later / Update now]
```

- Theme and language load **before** the first frame (no flash).
- After login (and on `/auth/me`), the app applies the user's saved `locale`, `theme_mode` and `accent_color` if they differ from the cached values, so language and theme follow the user to every device.
- The version check never blocks launch for more than 3 s. If it times out, the app continues.
- "Later" on an optional update hides the dialog until the next launch.

## 2. Authentication Flows

### 2.1 Login

```
Login
 ├─ Enter phone/email + password → "Sign in"
 │    (phone with or without +91 / 91: 9876543210, +91 98765-43210 …)
 │    ├─ 200 → save token → Home
 │    ├─ 422 → field errors under inputs
 │    ├─ 400 "Invalid credentials" → error text above the button
 │    └─ 429 → "Too many attempts. Try again in 15 minutes"
 ├─ "Forgot password?" → Forgot Password (2.2)
 └─ Language switch (EN / বাংলা)
```

### 2.2 Forgot password (3 screens)

```mermaid
flowchart LR
    A[Email screen] -- POST /auth/forgot-password --> B[Verify OTP screen]
    B -- POST /auth/verify-otp → reset_token --> C[New Password screen]
    C -- POST /auth/reset-password --> D[Login + toast 'Password changed']
    B -- Resend after 60s --> B
    B -- 5 wrong tries --> A
    C -- token expired / used --> A
```

| Screen | Behaviour |
|---|---|
| ① Email | Validate the email format → send → always show "If this email is registered, an OTP has been sent" → go to ② (the email is passed along) |
| ② Verify OTP | Shows the **full email in its own card with a "Change" button** next to it → back to ① with the email filled in, so a typo is easy to spot and fix. 6 boxes, auto-submit on the 6th digit. Wrong → "Wrong OTP · N tries left". 60 s resend countdown |
| ③ New Password | The `reset_token` is held in memory only (route argument). New + confirm. Back → confirm "Cancel password reset?" → Login |

### 2.3 Logout

Drawer or Settings → "Log out" → confirm dialog → `POST /auth/logout` → clear the token and in-memory state → Login. The token is cleared locally even if the request fails.

### 2.4 Session expiry (global)

Any API call returning **401** → clear the token → Login with the toast "Session ended, please log in again". This happens when the user was deactivated, their password was reset by someone else, or they logged out on this device elsewhere.

## 3. Navigation Structure

### 3.1 Shell

```
┌──────────────────────────────────────────┐
│ ☰  Section title                         │   ← app bar: ☰ opens the drawer
├──────────────────────────────────────────┤
│  (screen content)                        │
├──────────────────────────────────────────┤
│   Home │ Sales │ Attendance │ Expenses    │   ← phone: bottom nav (4 items)
└──────────────────────────────────────────┘
☰ (app bar, left) → opens the side drawer:
  Dashboard · Sales · Customers · Products
  Labours (labour list only) · Attendance · Expenses · Reports · Users · Settings
  [Need help?]  ·  Log out
```

- **Tablet (≥ 600 dp):** navigation rail with the same 4 items; ☰ in the app bar opens the drawer. **Desktop/Web (≥ 1024 dp):** a persistent, collapsible sidebar with every section (no ☰).
- When a drawer section (Customers, Reports …) is open, no bottom/rail item is highlighted.
- Web URLs have no `#`: `/expenses`, `/sales/<uuid>` (path URL strategy; Nginx serves `index.html` for unknown paths).
- **Every screen has its own URL**, also screens opened with `push()` (forgot password, OTP, new password, galleries) — `GoRouter.optionURLReflectsImperativeAPIs = true`. Private values (email, reset token) travel in `extra`, never in the URL; refreshing `/forgot-password/verify` or `/reset` returns to `/forgot-password`.
- Each bottom tab keeps its own navigation stack (go_router `StatefulShellRoute`). Opening a section from the bottom nav, rail or drawer **always shows its list** (`goBranch(index, initialLocation: true)`), even if a detail page was left open there before.
- **The app bar stays still while swiping:** the pager draws one fixed bar (with a shadow); only the title and buttons cross-fade. The bottom bar has a shadow too.
- **Opening and closing pages (everywhere):** the app bar stays in place and only its title and buttons change (cross-fade); the page under it changes with a quick fade. The page left behind stays fully drawn, so nothing flashes white when you come back (2026-11-16).
- **A section left on an inner page** (a form or detail page) through the bottom bar or drawer is put back on its list, so a later swipe to it shows the list and swiping keeps working.
- **Swipe between tabs (phone and tablet), like WhatsApp:** on the first screen of Home, Sales, Attendance or Expenses, swipe left / right to go to the next / previous bottom-bar section; the page follows the finger and a short drag springs back. A bottom-bar tap slides there too. Swiping does not work on detail pages and forms (their own horizontal gestures stay theirs), in drawer sections, or on desktop. Each section keeps its own state and scroll position while you swipe.
- The system status bar (clock, battery) is black on every screen.
- **Back button — what is open on top closes first:** the drawer, a dialog, a bottom sheet or a ⋮ / long-press menu. Only when nothing is open does back change the page.
  - Android: back pops the section's stack; on a section's first screen it goes to Home; on Home it leaves the app (there is no "press back again" prompt).
  - Web, after the app closes a page itself (Save on a form, the ← arrow): the browser history steps back too, so the closed page is not "behind" you. Example: list → edit → Save → list; browser back now goes to the page before the list, not to the edit form again. (Browser **forward** can still reopen the closed page.)
  - Web: the browser's back button follows the same rule. With the drawer, a dialog, a sheet or a menu open it closes it, keeps the page and puts the current URL back in the address bar; with nothing open it goes to the previous page.

> Drawer items Purchases · Suppliers · Raw materials come after Expenses (§8.1).

### 3.2 Route table (go_router)

| Route | Screen | Notes |
|---|---|---|
| `/splash` | Splash | Initial route |
| `/update-required` | Forced update | No way out except Update |
| `/login` | Login | Public |
| `/forgot-password` | ① Email | Public |
| `/forgot-password/verify` | ② Verify OTP | `extra: email` |
| `/forgot-password/reset` | ③ New password | `extra: reset_token` |
| `/home` | Dashboard | Tab 1 |
| `/sales` | Sales list | Tab 2 |
| `/sales/new?type=instant\|booking` | Sale form | |
| `/sales/:id` | Sale detail | |
| `/sales/:id/edit` | Sale form (edit) | |
| `/attendance?date=` | Attendance | Tab 3 |
| `/expenses` | Expense list | Tab 4 |
| `/expenses/new` · `/expenses/:id/edit` | Expense form | `/expenses/:id` redirects to the edit form (no detail page) |
| `/purchases` · `/purchases/new` · `/purchases/:id` · `/purchases/:id/edit` | Purchases | `/purchases?status=paid\|partial\|due\|unpaid` opens the list filtered (§8.1) |
| `/suppliers` · `/suppliers/new` · `/suppliers/:id` · `/suppliers/:id/edit` | Suppliers | |
| `/raw-materials` · `/raw-materials/new` · `/raw-materials/:id` · `/raw-materials/:id/edit` | Raw materials | |
| `/customers` · `/customers/new` · `/customers/:id` · `/customers/:id/edit` | Customers | |
| `/products` · `/products/new` · `/products/:id` · `/products/:id/edit` | Products | `:id` is a read-only detail page |
| `/labours` · `/labours/new` · `/labours/:id` · `/labours/:id/edit` | Labours (tab 1) | |
| `/reports` | Reports = net profit | Old `/reports/:type` links redirect to `/reports` |
| `:id` in every route | | A UUID (v7), not a number |
| `/users` · `/users/new` · `/users/:id` · `/users/:id/edit` | Users | |
| `/profile` · `/profile/edit` · `/profile/password` | My profile | |
| `/settings` · `/settings/factory` · `/settings/appearance` · `/settings/language` · `/settings/about` | Settings | |

**Redirect rule:** while the session is checked → `/splash`. Signed out → any private route redirects to `/login?from=<page>` (Home is never kept, it is the default). Signed in → `/splash`, `/login` and `/forgot-password*` redirect to the `from` page (only internal, private pages) or `/home`. So a deep link such as `/sales/<uuid>` opens after login. `from` is **base64url** (`/login?from=L3NhbGVz` = `/sales`), because Flutter web shows percent-encoded values decoded in the address bar.

## 4. Dashboard (Home)

```
Home (no greeting, name, factory or date line; the page starts with the hero card)
 ├─ Pull to refresh → GET /dashboard
 ├─ Hero "Today's Sales" (light card; tap) → /sales?period=today
 ├─ KPI "Total due" → /customers?filter=due
 ├─ KPI "Deliveries today" → information only
 ├─ KPI "Present today" → /attendance (today)
 ├─ KPI "Month expenses" → /expenses
 ├─ KPI "Month purchases" → /purchases
 ├─ KPI "Supplier due" → /purchases?status=unpaid
 ├─ Quick: New Sale → /sales/new?type=instant
 ├─ Quick: New Booking → /sales/new?type=booking
 ├─ Quick: Attendance → /attendance
 ├─ Quick: Add Expense → /expenses/new
 ├─ Recent sales row → /sales/:id
 └─ App bar: language (popover: English / বাংলা) · appearance (popover) · bell
```

KPI cards show the label and value on the left and the icon on the right. While loading, the hero card and the KPI cards show skeletons.

## 5. Sales Flows

### 5.1 New sale (instant or booking)

```mermaid
flowchart TD
    A[Sale form] --> B[Type: Instant / Booking]
    B --> C[Customer picker sheet]
    C -- search + select --> D
    C -- '+ New customer' --> C2[Inline form: name, phone optional, address] --> D
    D[Items: add product → qty → price prefilled] --> E[Transport, Discount, Tax %]
    E --> F[Payment received now + method]
    F --> H[Sticky summary: Total · Due]
    H --> I[Save → POST /sales]
    I -- 201 --> J[Back to the sales list, reloaded + toast 'Sale saved']
    I -- 422 --> K[Scroll to first error]
```

**Form behaviour**
- The summary bar updates live on every change (a local preview). The server's numbers are final after save.
- New customer inline: the phone is optional. A duplicate phone (422 with `existing_customer_id`) shows "This phone belongs to Rahim Traders · Use this customer".
- Products: only active ones are shown. Selecting one fills `unit_price` from the product's price, and it stays editable. There is no cost and no unit.
- Tax: a percentage (0–100) on `subtotal + transport − discount`. Total = that amount + tax.
- Each item card has a remove (✕) button, and at least 1 item is required.
- Payment amount above the total → inline error "Cannot be more than total ₹33,500".
- Leaving with unsaved changes → "Discard this sale?" dialog.
- The form state survives a network error (Retry keeps all the input).
- After save: a new sale returns to the list. An edit opened from the list returns to the list; an edit opened from the detail page returns to the detail page. The form is popped, never stacked.

### 5.2 Sale detail actions

The app bar has ✏ **Edit** and a **⋮** menu. In the body, the Deliveries section of a Booked booking ends with an **Add delivery** button (phone and tablet), and on desktop (≥ 1024 px) a side **Actions** card has Add payment · Add delivery · Close booking under the same conditions as the menu. The Deliveries section can be filtered by product and date range and sorted newest/oldest first; filters only hide rows (2026-12-11).

| Action | Where / shown when | Flow |
|---|---|---|
| **Edit** | ✏, not cancelled | `/sales/:id/edit`. If the new total < paid → server 400 shown as a message |
| **Add payment** | ⋮, due > 0 and not cancelled | Bottom sheet: amount (prefilled with the due), date (today), method, note → `POST /sales/:id/payments` → refresh |
| **Add delivery** | ⋮ (also the sales list row menu), booking + `booked` | Sheet: delivered date (today), a quantity field per item (every item, also fully delivered ones; helper "To deliver: X"), note. More than what is left is allowed (2026-12-10): Save first asks "Deliver more than booked?" with one line per item ("Cement Brick: 320 extra × ₹6 = ₹1,920"), "The bill goes up by ₹X." and "Tax is added on top." when the sale has tax → `POST /sales/:id/deliveries` → refresh. The item then simply shows the delivered quantity (10,320 × ₹6). When nothing is left the sale becomes Delivered |
| **Mark delivered** | sales list row menu only (not on the detail page), booking + `booked` | Sheet: delivered date (today) → `POST /sales/:id/deliver` (delivers everything still left) |
| **Close booking** | ⋮, booking + `booked` with at least one delivery | Confirm "Undelivered quantities will be removed and the bill reduced" → `POST /sales/:id/close` |
| **Cancel booking** | ⋮, booking + `booked` | If it has deliveries → dialog "Remove deliveries first, or close the booking". If it has payments → dialog "Remove payments first (refund)". Else confirm → `POST /sales/:id/cancel` |
| **Delete sale** | ⋮ | Confirm "Delete INV-000101? It will be removed from all reports" → `DELETE /sales/:id` → back to the list |
| **Delete payment** | long press a payment row | Confirm → `DELETE …/payments/:id` |
| **Delete delivery** | long press a row in the Deliveries section (desktop table: the row's ⋮) (any booking that is not cancelled, delivered and closed too) | Confirm → `DELETE …/deliveries/:id` (the quantities go back to "to deliver"; a delivered or closed booking goes back to Booked) |
| **Call / WhatsApp** | icon buttons (with tooltips) on the customer card, only if the customer has a phone | `url_launcher` (`tel:` / `https://wa.me/91…`) |
| **Send receipt on WhatsApp** | ⋮ (disabled with "No phone number for this customer" when the customer has no phone) | Build the PDF → Android: WhatsApp (or WhatsApp Business) opens the customer's chat with the PDF attached and a line "Factory: receipt INV-…. Total ₹…, due ₹…." → the user taps Send. Web / Windows: the PDF is saved (downloaded) and the chat opens on wa.me with that line, to attach the file there. No WhatsApp → "WhatsApp is not installed on this phone" |
| **Share receipt** | ⋮ | Build the PDF on the device (factory profile from `GET /settings/factory`) → share sheet (WhatsApp, mail, Files …; on the web it downloads, on Windows a save dialog). Failure → "Could not make the receipt" |
| **Print receipt** | ⋮ | Same PDF → system print dialog (also offers "Save as PDF") |

On a booking the summary card adds, under Paid, the line **"Advance left (not delivered yet)"** = paid − value delivered (blue `info`; e.g. paid ₹100, delivered ₹42 → ₹58), or, when the delivered value is more than paid, **"Due for delivered goods"** = value delivered − paid (red `error`). The page shows the totals including the tax line, and has pull to refresh. On
a non-cancelled booking, every item row also shows its delivered and
still-to-deliver quantity, the value still to deliver, and a progress bar; the
summary card adds "Value delivered" and "Value to deliver" (sum of the
deliveries' amounts, and total minus that) above paid and due. The due stays
total minus paid. Payment and delivery rows do not show who entered them; the delivery history below remains the source for
the date, note and quantities of each individual delivery. A booking has no
planned delivery date or delivery address; those details are entered only when
an actual delivery is added.

### 5.3 Sales list

- Tabs: All / Instant / Booking. Filter sheet: date range presets + status chips. Search by customer, phone or invoice no. (debounced 400 ms).
- Flat rows (no card border or background). Tap → detail. **Long press → action menu** next to the row.
- Endless scroll (`page`, `limit=20`) with no "Showing x of y" line, pull to refresh, a skeleton shaped like the list while loading, and an empty state with a "New sale" button.

## 6. Customers & Products

```
Customers list ─ search / "Has due" chip ─ FAB → Customer form (name, phone optional, address) → Save → back to the list
Customer row   ─ name · phone ("-" when none) · due; no address
               ─ tap → detail · long press → View · Edit | Call · WhatsApp (if phone) | Deactivate/Activate | Delete
Customer detail ─ ✏ Edit · ⋮ (same actions)
                └─ Stat cards 2 × 2 (Purchases · Paid · Due · Sales; open bookings count) → "Sales" + a line → Sales list (paginated) → Sale detail

Products list ─ search / Active-Inactive toggle ─ FAB → Product form (name, price, notes) → Save → back to the list
Product row   ─ tap → Product detail · long press → View · Edit | Deactivate/Activate | Delete
Product detail (read only: name, price, status, notes) ─ ✏ Edit · ⋮ → Deactivate/Activate | Delete
                 (409 on delete → "Product is used in sales. Deactivate instead?")
Product form  ─ only the fields and Save (no Deactivate / Delete here)
```

A product has a **price only**: no unit and no cost.

## 7. Labours & Attendance

### 7.1 Labours

```
Labours section = the labour list only (`/labours`), with no financial records.

Labours list ─ search ─ FAB → Labour form: name, phone, address, joining date
Labour row   ─ name · today's Present / Absent state
             ─ tap → detail · long press → View · Edit | Call | Deactivate/Activate
Labour detail ─ Info · attendance mini calendar
             ─ ✏ Edit · ⋮ → Deactivate (asks for the leaving date)
```

### 7.2 Attendance

```mermaid
flowchart TD
    A[Attendance: date = today] --> B[GET /attendance?date]
    B --> C[List of labours, each with a switch: on = Present, off = Absent]
    C --> D[Turn a switch on or off]
    D --> E[PUT /attendance with that one labour]
    E -- ok --> F[Count line updates: '12 present · 5 absent']
    E -- failed --> G[Switch goes back + error message]
    A -- date picker / ‹ › --> B
```

The list loads **20 labours at a time** (by name) and the next 20 near the end; the search runs on the server a moment after typing stops; the count line ("12 present · 5 absent") counts every labour of the day, not only those loaded.

Attendance always opens on today: a past day picked with ‹ / the calendar is reset to today when you leave the section (another bottom-bar section or the drawer).

- There is **no half day**, no "Mark all present" and **no Save button**: each switch saves at once.
- Saving a switch does not reload the day: the list stays on screen (no skeleton). The day reloads in the background, rows kept, only when a labour is added or changed elsewhere.
- Present stores a row in `attendances`; absent removes the row (no row = absent).
- Future dates are disabled in the picker and on the › arrow.
- The list has a search box.
- Each row shows the labour's name and the Present / Absent switch; there is no money on this screen (wages are paid outside the app).
- Only the switch marks attendance; tapping the row does nothing.

## 8. Expenses

```
Expenses list → GET /expenses
 ├─ "Spent" card: the total for the current filter (light card, like Home's hero)
 ├─ Search box + filter button (right of the search box)
 │     └─ Filter sheet: period (Today · This week · This month · All …) and category
 ├─ FAB → Expense form: date, category (any text; one row of small chips, scrolled sideways, suggests used + default names), amount, note
 │        → Save → POST /expenses → back to the list
 └─ Row: tap → Expense form (edit) · long press → Edit | Delete
```

A category is **free text** saved on the expense. There is no category list to manage.

### 8.1 Purchases, suppliers & raw materials

Raw materials (cement, stone chips, fly ash …) are bought from suppliers. A purchase can be paid in part now and the rest later. API: [07-API §13](07-API-Reference.md#13-suppliers-raw-materials--purchases); tables and rules: [05-Backend-Schema](05-Backend-Schema.md) §3.17–3.21, §4.4–4.5.

```
Purchases list (/purchases) → GET /purchases
 ├─ Summary card: Total · Paid · Due of the current filter (all pages)
 ├─ Search box (purchase no., supplier name or phone; 400 ms) + filter button
 │     └─ Filter sheet: date range and payment status; ?status= opens the list pre-filtered
 ├─ Rows: purchase no. · supplier · date · total · status pill; infinite scroll, newest first
 ├─ FAB → Purchase form
 └─ Row tap → Purchase detail

Purchase form (/purchases/new · /purchases/:id/edit)
 ├─ Supplier: search picker, or add a new supplier inline
 ├─ Date
 ├─ Items: raw material picker · quantity · price (pre-filled from default_price, editable) · line total
 ├─ Transport · discount · tax
 ├─ Payment now (new purchase only; later payments are added on the detail page)
 ├─ Notes
 ├─ Live Total · Due (Decimal)
 └─ Save → POST / PUT /purchases → detail · leaving with changes → "Discard changes?"

Purchase detail (/purchases/:id)
 ├─ Purchase no. and status pill · ✏ Edit in the app bar
 ├─ Supplier card (Call / WhatsApp)
 ├─ Items · money summary (subtotal, transport, discount, tax, total, paid, due)
 ├─ Payments: a row per payment; long press → Delete (confirm)
 └─ ⋮ → Add payment (amount defaults to the due) · Delete purchase (confirm)

Supplier detail (/suppliers/:id)
 ├─ Contact card (Call / WhatsApp) · totals: Purchases · Paid · Due
 ├─ Their purchases (paginated) → Purchase detail
 └─ ✏ Edit · ⋮ → Deactivate / Activate · Delete

Raw materials (/raw-materials) ─ list · form (name, default price) · detail (✏ Edit · ⋮ → Deactivate / Delete)
```

- **Rules:** no bookings, deliveries, cancel, stock or units. A purchase counts in net profit at its full total on the purchase date.
- **Errors:** an edit that makes the total lower than what is already paid → 400; deleting a purchase that has payments, or a supplier / raw material that is used → 409 (the dialog stays open with the message).
- Record raw materials as **purchases, not expenses** (expense categories are free text, so nothing blocks it, but the money would be counted twice if both are used).
- **List order:** purchases, suppliers and raw materials are newest first (migration 0033).
- **Cache:** any purchase or payment change reloads the purchases list, the supplier, Home and Reports.
- **Strings:** every label is in `app_en.arb` and `app_bn.arb`.

## 9. Reports (net profit)

Since 2026-11-16 Reports is one screen: the net profit report (the list of six reports was removed; old `/reports/<type>` links open `/reports`).

```
Reports (/reports) = Net profit (app bar title: "Reports", like the sidebar)
 ├─ Period: phone (< 600 dp) = one "📅 This month ▾" button that opens a sheet with the 7 presets (tick on the current one);
 │          tablet / desktop = the same 7 as chips: Today · Last 7 days (today and the 6 days before) · This month (default) ·
 │          Last month · Last 3 months (this month and the 2 before, from the 1st) · This year · Custom (date range picker)
 │          Picking the period already on screen (or the same custom range) does nothing; a custom range must end by today
 │          and start before it ends ("Invalid date range" otherwise). Only the newest request's answer is shown.
 ├─ The dates (+ "Updating…" while a new period loads) · Export → PDF / Excel with a Purchases column (made on the device;
 │          share / print / save; downloaded on the web). Export is off while loading, while stale and on error, so the file
 │          is always exactly the report on screen.
 ├─ Net profit card (large): amount + badge Profit (green) / Loss (red) / Break-even (neutral)
 ├─ 3 KPI chips (Home style): Sales (with tax) · Purchases · Expenses
 ├─ Comparison: Sales vs Purchases vs Expenses as horizontal bars (longest = 100 %)
 │   (desktop ≥ 1024 dp: net card + chips on the left, comparison on the right)
 ├─ Product sales: chips Revenue · Quantity → a donut of the top 5 products + "Others", then a row per product sold
 │   (name · quantity · amount before tax · share %), highest first. More than 5 products → an "Others · N" legend under the
 │   donut. Products with different units → a note that the Quantity donut mixes units. No sales → no donut, "No data".
 ├─ Monthly trend: chips Net profit · Sales · Purchases · Expenses pick the bar chart (losses red, under a zero line; tap a bar)
 ├─ By month, newest first: phone / tablet = a card per month (month · net profit, then Sales · Purchases · Expenses);
 │   desktop = one table (Month · Sales · Purchases · Expenses · Net profit)
 ├─ Loading (first time): the same sections with placeholders of the loaded size (net card, chips, bars, donut, two product
 │   rows, chart, two month cards / table rows), so nothing moves. Later loads keep the old numbers at 55 % opacity with a thin
 │   progress bar (no bar with reduced motion). Error → the error card with Retry.
 └─ Pull to refresh; any data change (sale, delivery, payment, purchase, expense …) reloads it
```

**Net profit = sales with tax (delivered in the period) − purchases (full total by purchase date) − expenses.** The formula is unchanged; its limits:

- Tax (GST) and transport charged on the sale are counted in Sales, so they appear as income although tax is owed to the government.
- Purchases are counted in full on their purchase date, not when the material is used (no cost of goods sold / stock valuation), so a month with a big purchase looks worse and the next months look better.
- Paid and unpaid amounts are mixed: an unpaid sale still counts as income, an unpaid purchase as a cost (accrual, not cash).

**Why Sales (with tax) can differ from the product rows' total.** Product rows are the line amounts before tax, before the sale's discount and without transport. Sales (with tax) is the invoice total: lines − discount + transport + tax. Example (Nov–Dec 2026 data): product rows were ₹236 more than Sales because the discounts were ₹266 (Nov ₹216 + Dec ₹50), transport ₹30 and tax ₹0 (266 − 30 = 236). Nothing is missing; the numbers measure different things.

## 10. Users & Profile

```
Users list (current user hidden) ─ search ─ FAB → Add user form (name, phone, email, password)
User row ─ like a customer row: name · phone ("-" when none) · "Inactive" when deactivated; no last login
User detail ─ ✏ Edit · ⋮ → Reset password (dialog: new + confirm) · Deactivate / Activate (confirm)
Empty list → "Only you so far · Add user"

Desktop: the list is a table (name, phone, email, last login, status); phone/tablet: cards.
Last login is shown in the device's local time.

My Profile (Settings or drawer header tap; the drawer also has a sun/moon Light ↔ Dark toggle)
 ├─ Edit profile (name, phone, email) → PUT /auth/me
 └─ Change password (current, new, confirm) → PUT /auth/password → toast "Password changed. Other devices were logged out"
```

## 11. Settings

```
Settings
 ├─ My profile → §10
 ├─ Factory profile → name, owner name, phone, email, address, GST number (optional, 15-char GSTIN, upper case), invoice prefix → PUT /settings/factory
 ├─ Appearance → mode, accent (applied instantly, saved locally and to the account with PUT /auth/preferences), font size (saved locally)
 ├─ Language → English / বাংলা (applied instantly, saved locally and to the account with PUT /auth/preferences)
 ├─ About & Updates → app version + build → "Check for updates" → §12
 └─ Log out → §2.3
```

## 12. App Update Flow

```mermaid
flowchart TD
    A[GET /app/version?platform&build] --> B{update_available?}
    B -- no --> Z[Continue / 'You are up to date']
    B -- yes --> C{force_update?}
    C -- yes --> F[Update Required screen]
    C -- no --> D[Dialog: notes · Later / Update now]
    D -- Later --> Z
    D -- Update now --> E{Platform}
    F --> E
    E -- Android --> AN[Download APK with progress → open installer]
    E -- Windows --> WI[Download EXE with progress → run installer → exit app]
    E -- Web --> WE[Reload page, bypassing cache]
    AN -- download failed --> R[Error + Retry]
    WI -- download failed --> R
```

- The start-up check runs once per launch, in the background; an optional update's dialog waits until the splash screen is gone (on the login page or Home). A failed check (no network) is ignored until the next launch.
- Settings → About & Updates → "Check for updates": "You have the latest version" (toast), the dialog, or the forced screen.
- Android (checked on an Android 16 emulator, 1.1.0 → 1.1.1): the first time, the system asks to allow "Install unknown apps" for FlyAsh → Settings → allow → back. Android then returns to the app without installing, so the hint says "allow it, come back and tap Update again"; the second tap reuses the finished download and opens the installer at once. Google Play Protect may then offer a scan ("More details → Install without scanning" also works).
- A download in progress can be cancelled from an optional update (Cancel), but not from a forced one. Download failed → error line + **Retry**.
- Web: "Update now" is **Reload** (nothing to download).

## 13. Common Behaviour (all screens)

| Situation | Behaviour |
|---|---|
| First load | Skeleton placeholders shaped like the screen: list (with the search box), detail and form pages each have their own. No plain spinner |
| Refresh | Pull to refresh on every list, every detail page and the dashboard; it always asks the server (skips the cache) |
| Cache | A screen opened again within 60 s (tab switch, back, same filter) shows at once from the in-memory cache |
| After a change | Only the screens showing the changed data reload, **in the background** (rows stay, no skeleton). E.g. a new sale reloads Sales, Customers and Home, not Products (02-TRD §7.5) |
| Optimistic updates | Deactivate / activate, delete (rows and payments) and attendance switches change the screen at once; if the server refuses, the change is undone and its message is shown |
| Pagination | Endless scroll: load the next page at 80% scroll, with a footer spinner. No "Showing x of y" line anywhere (lists and picker sheets) |
| Order | **Every list shows the newest first** by the time the record was created (`created_at desc`, then `id desc` for a stable order; since 2026-11-29 also sales, purchases, suppliers and raw materials): sales, purchases, customers, suppliers, products, raw materials, labours, expenses, users; payments in a sale. On purpose not: customers filtered by "has due" (largest due first) and attendance (by name, for marking) |
| Search | Every search box has an ✕ to clear it. Leaving a section clears its search, so a section opened again shows everything. Attendance also goes back to **today** when you leave it (a past day picked with ‹ or the calendar is not kept) |
| Deletes | "Keep this" / "Yes, delete". The dialog waits for the server (buttons off, spinner next to "Yes, delete"); deleted → it closes and the row goes; refused → the message shows in the dialog and as a toast, the dialog stays open until the user closes it. Rows are never removed before the server confirms |
| Dialogs | Compact on phones: 15 px title, 40 px buttons |
| Money | `₹450` for whole amounts, `₹0.11` / `₹800.50` when there are paise (everywhere: lists, details, forms) |
| Skeletons | Shaped like each screen's own rows; fixed texts (titles, labels such as "present · absent", quick actions) show as text, only values are placeholders |
| Numbers | Home and stat-card numbers count up when they appear |
| List rows | Flat (no border, no own background). Tap opens the item; **long press opens its action menu** (a popup next to the row) |
| After save | Create → back to the list. Edit → back to where it was opened from (list or detail). Forms are popped, so no extra screens stay in the stack |
| Detail actions | ✏ Edit in the app bar; other actions in the ⋮ menu |
| List → detail | Products, customers, labours, users: the detail page opens at once with the row's data (no skeleton) and the avatar flies from the row to the header; the latest data then loads in the background. From a link or after a refresh it loads with a skeleton |
| Motion | Rows fade in one after another on first load; tappable cards squash a little while pressed; dialogs sit slightly above the middle. All of it is off with "Reduce motion" |
| Phone input | Typing or pasting `+91 98765-43210` or `098765 43210` gives `9876543210` |
| Haptics | A light tick with the attendance switch; a strong buzz when a delete is refused and the row comes back |
| Empty | Illustration + hint + primary action |
| No internet | Inline "No internet connection" + Retry. Forms keep the typed data |
| Server error (500) | "Something went wrong. Please try again" + Retry |
| Validation (422) | Error text under each field, scroll to the first error |
| Business rule (400 / 409) | Show the server `message` in a dialog or snackbar |
| Success | Snackbar 3 s (with Undo for deletes where possible) |
| Destructive actions | Always a confirm dialog with a red action button |
| Double submit | The Save button shows a spinner and is disabled until the response arrives |
| Money input | Numeric keyboard, ₹ prefix, Indian grouping while typing |
| Dates | Default = the factory's today from the `X-Business-Date` header (not the device clock). Future dates are blocked where the PRD says so. Timestamps (`created_at` …) are shown in the device timezone; business dates (`sale_date` …) are shown as is |
