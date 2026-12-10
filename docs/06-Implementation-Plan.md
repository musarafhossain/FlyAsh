# 06 · Implementation Plan: FlyAsh

| | |
|---|---|
| **Document** | Step-by-step build plan for v1 |
| **Version** | 1.0 |
| **Date** | 2026-11-08 |
| **Related docs** | 01-PRD · 02-TRD · 03-AppFlow · 04-UI-UX-Design-Brief · 05-Backend-Schema |

---

## 1. Approach

- **Vertical slices:** each module is built end to end (migration → API → Flutter screens → test), so something usable exists after every step.
- **Foundation first:** response format, auth, theme, networking and pagination are built once in Steps 1–3 and reused everywhere.
- **One step = one or more git commits.** A step is "done" only when its checklist passes.
- Backend: `F:\FlyAsh\backend` · App: `F:\FlyAsh\app` · Docs: `F:\FlyAsh\docs`.

## 2. Step Overview

| Step | Name | Depends on | Size |
|---|---|---|---|
| 0 | Project setup | — | S |
| 1 | Backend foundation | 0 | M |
| 2 | Backend auth, users, password reset | 1 | M |
| 3 | Flutter foundation (theme, router, network, widgets) | 0 | L |
| 4 | Flutter auth, profile, users | 2, 3 | M |
| 5 | Products | 3 | S |
| 6 | Customers | 3 | S |
| 7 | Sales (core) | 5, 6 | L |
| 8 | Sales extras: payments, bookings, receipt PDF | 7 | M |
| 9 | Labours & attendance | 3 | M |
| 11 | Expenses | 3 | M |
| 12 | Dashboard | 7, 9, 11 | S |
| 13 | Reports & export | 8, 10, 11 | M |
| 14 | Settings, factory profile, localization | 4 | M |
| 15 | App update system | 14 | M |
| 16 | Testing, polish & QA | all | M |
| 17 | VPS deployment & first release | 16 | M |
| 18 | Raw material purchases ✅ | 13 | L |

S = about 1–2 days, M = about 3–4 days, L = about 5–7 days (one developer).

---

## 3. Steps in Detail

### Step 0 · Project setup
- [ ] `git init` in `F:\FlyAsh`, `.gitignore` (node_modules, build, .env, .dart_tool …), first commit with `docs/`
- [ ] XAMPP: start MySQL (MariaDB), create the DB `flyash` with `utf8mb4_unicode_ci`
- [ ] Create the Adonis API project in `backend/` (AdonisJS 7 API starter on Node 24, Lucid with mysql2, auth with access tokens, VineJS)
- [ ] Create the Flutter project in `app/` (`--platforms=android,web,windows`, org `com.flyash`)
- [ ] `.env.example` for the backend, `README.md` per project with run commands

**Done when:** `npm run dev` serves `GET /` on :3333, and `flutter run -d chrome` and `-d windows` show the default app.

### Step 1 · Backend foundation
- [ ] `helpers/api_response.ts` (`ok`, `paginated`, `fail`) exactly as in TRD §5.2
- [ ] Exception handler: 422 / 404 / 401 / 429 / 400 / 409 / 500 → the standard envelope
- [ ] `force_json` middleware, CORS config, `APP_TIMEZONE` date helper ("today" in IST)
- [ ] Shared VineJS rules: phone, money, pagination (`page`, `limit` ≤ 100)
- [ ] `GET /api/v1/health`
- [ ] All migrations from 05-Backend-Schema §3 + seeders (factory settings). All ids are UUID v7
- [ ] Japa setup + a test for the response format and pagination meta

**Done when:** `node ace migration:fresh --seed` builds all 16 tables, and `/health` returns the envelope.

### Step 2 · Backend auth, users, password reset
- [ ] `User` model, access tokens (no expiry), `node ace user:create`, `node ace user:reset-password`
- [ ] `POST /auth/login` (phone or email), `logout`, `GET/PUT /auth/me`, `PUT /auth/password` (revokes the other tokens)
- [ ] Auth middleware rejects inactive users. `last_login_at` is updated on login
- [ ] Limiter on login (5 / 15 min)
- [ ] `/users` CRUD, status and password reset. Excludes / blocks your own id. Revokes tokens on deactivate or reset
- [ ] `@adonisjs/mail` (log mailer in dev), `password_reset_otps`, `forgot-password` → `verify-otp` (signed `reset_token` via `encryption.verifier`) → `reset-password`
- [ ] `created_by` auto-fill hook (a reusable mixin)
- [ ] Tests: login, inactive user 401, OTP wrong-attempts, expired or used reset token

**Done when:** the whole auth + users API works in an HTTP client (Bruno / Postman collection saved in `backend/api-collection/`).

### Step 3 · Flutter foundation
- [ ] Folder structure from TRD §7.1. Packages from TRD §7.2. `build_runner` set up
- [ ] **Theme:** tokens, 5 accents × light/dark, `ThemeController` (cached locally and loaded before `runApp`, synced with `PUT /auth/preferences`), font scale, Inter + Hind Siliguri bundled
- [ ] **Core widgets** (04-UI-UX §9): AppBar variants, HeroCard, KpiChip, QuickActionTile, SearchBar, StatusPill, SegmentedTabs, PeriodSelector, ProgressRing, LineItemSummaryCard, buttons, inputs (money, stepper, date), EmptyState, ErrorState, Skeleton, ConfirmDialog
- [ ] **Widget gallery** page (debug only) showing every widget in all 10 theme combinations
- [ ] **Network:** Dio client, auth interceptor, `ApiResponse<T>`, `Paginated<T>`, `Failure` mapping, `Result<T>`
- [ ] **Dates:** `BusinessDate` provider fed by the `X-Business-Date` header (the app's only "today"); timestamps → `toLocal()`, business dates shown as is (TRD §4.3)
- [ ] **Pagination:** `PagedList<T>` + `PagedListController` (infinite scroll, refresh, search debounce, background revalidate)
- [ ] **Motion and design principles:** motion tokens, press squash, staggered rows, shared-element avatars, OKLCH avatar colours, forgiving phone input (04-UI-UX §14, 02-TRD §7.6)
- [ ] **Caching:** in-memory query cache with data tags, tag invalidation after writes, optimistic updates for status / delete / attendance (02-TRD §7.5)
- [ ] **Router:** go_router with shell + bottom nav / rail / sidebar (responsive), auth redirect, WhatsApp-style swipe between the bottom-bar sections on phone / tablet (`ShellPager`)
- [ ] **l10n:** ARB en/bn scaffolding. **Utils:** ₹ formatting (`en_IN`), dates
- [ ] Tests: money format, `ApiResponse` / `Paginated` parsing

**Done when:** the gallery looks right in all themes on Android, Web and Windows, and an empty shell with 5 tabs navigates correctly.

### Step 4 · Flutter auth, profile, users
- [ ] Splash (theme + token + `/auth/me`), Login, Forgot password ① ② ③, Logout, global 401 handling
- [ ] My Profile (view, edit, change password)
- [ ] Users list (current user hidden), add, edit, reset password, activate / deactivate

**Done when:** every auth flow in 03-AppFlow §2 and §10 works against the local API.

### Step 5 · Products
- [ ] API: CRUD, status, delete-if-unused (409), search, pagination
- [ ] App: list, form, activate / deactivate, delete with the 409 message

### Step 6 · Customers
- [ ] API: CRUD, unique phone (422 with `existing_customer_id`), `total_due` subquery, `has_due` filter, `/customers/:id/sales`
- [ ] App: list with due, form, detail with summary strip and sales list, call / WhatsApp

### Step 7 · Sales (core)
- [ ] API: `SaleService` (transaction, snapshots, `recalculate()`, invoice no.), `POST/GET/PUT/DELETE /sales`, list filters, inline new customer
- [ ] Rules: total ≥ 0, paid ≤ total, edit rejected if the new total < paid
- [ ] App: sales list (tabs, filters, search), sale form (customer picker + inline add, items, live summary), sale detail
- [ ] Tests: every formula in 05 §4.1, the edit rule, the inline customer with a duplicate phone

**Done when:** an instant sale with 2 items, transport, discount and a partial payment shows the correct total, due and status everywhere (tax % was added later: total = subtotal + transport − discount + tax).

### Step 8 · Sales extras
- [ ] API: payments add / delete, `deliver`, `cancel` (blocked with payments)
- [ ] App: add payment sheet, mark delivered, cancel
- [x] Receipt PDF (factory header + static logo, items, totals, paid, due) → share / print / save (F17, 2026-11-16)
- [ ] Tests: status transitions, the overpayment block, booking revenue counted on the delivered date
- [x] Partial deliveries for bookings: `sale_deliveries` tables (0029), `POST`/`DELETE` deliveries, `POST close`, revenue by delivery date, app Add delivery / Close booking / Deliveries list (2026-11-27)
- [x] Booking sale detail: every non-cancelled item shows delivered / remaining quantities and its delivery progress bar; delivery history retains the date and note per delivery (2026-11-27)
- [x] Booking detail clarity: summary shows value delivered / value to deliver, each item shows the value still to deliver, wording "ডেলিভারি বাকি" instead of "বাকি"; "by {user}" removed from payment and delivery rows (2026-11-30)
- [x] Delivery delete by long press also works on delivered/closed bookings (it reopens them as Booked); detail rows with a cut-off subtitle open on a tap to show the full text and close on the next tap (2026-11-30)
- [x] Sale detail: "Mark delivered" removed from the ⋮ menu (still in the sales list row menu); a booking's summary shows "Advance left (not delivered yet)" = paid − value delivered, or "Due for delivered goods" when more was delivered than paid (2026-11-30)
- [x] Over-delivery: a delivery may be more than what is left (client feedback: 10,000 booked, 10,320 taken). The extra is billed: the item's quantity grows to the total delivered, so total and due go up. The Add delivery sheet lists every item and confirms the bill increase before saving; error `sales.delivery_over_remaining` removed (2026-12-10)
- [x] Sale detail section headers: a + icon button on Payments (while a due is left) and Deliveries (while Booked) opens the Add payment / Add delivery sheet; the Add delivery button under the deliveries list is removed. Empty states (no payments, no deliveries, Home "No sales yet") show a round icon via the shared `EmptyCard` (2026-12-11)
- [x] Sale detail redesign, responsive (phone < 600 / tablet 600–1023 / desktop ≥ 1024): invoice no. only in the app bar, overview card without "Entered by", compact customer card with Call / WhatsApp icon buttons, overall delivery progress by value, item cards with Ordered / Delivered / Remaining + % + ₹ pending, deliveries filter (product, date range, sort) grouped by month, desktop KPI row + items / deliveries tables + side Actions card. No API or calculation change (2026-12-11)

### Step 9 · Labours & attendance
- [ ] API: labours CRUD + status (left date), `GET/PUT /attendance`, labour monthly calendar
- [ ] App: labours list, form, detail. Attendance screen (date picker, one Present switch per labour that saves at once, count line; no half day, no Save button)

### Step 11 · Expenses
- [ ] API: expenses CRUD + `period_total` (category is free text), `GET /expense-categories` (name suggestions)
- [ ] App: expense list (total card, search, filter sheet for period + category), form with a free-text category and suggestion chips

### Step 12 · Dashboard
- [ ] API: `DashboardService` → `GET /dashboard` (05 §5.8)
- [ ] App: hero, KPI row, quick actions, recent sales (no greeting header). Every card links to its screen

### Step 13 · Reports & export
- [x] API: the 6 report endpoints (05 §5.9) using `ReportService`
- [x] App: reports grid, report screen (period presets, summary, `fl_chart` chart, table), PDF + Excel export (F16, 2026-11-16). Later the same day: Reports = the net profit report only
- [x] Test: net profit = sales with tax − expenses on sample data (`reports.spec.ts`)
- [x] App (2026-12-11): Reports redesigned as a responsive dashboard: period sheet on phone / chips on tablet and desktop, large net profit card with a Profit / Loss / Break-even badge, Home-style KPI chips, comparison bars, product donut (Revenue / Quantity, top 5 + Others), trend chart, month cards (table on desktop); placeholders match the loaded layout, stale data stays visible and Export is off while loading or on error. Formulas and export unchanged (03 §9 lists the formula's limits). Tests in `reports_test.dart`
- [x] App (2026-12-11): screenshot check of Reports (phone / tablet / desktop, light / dark, Bangla / English): narrow KPI chips hide the icon and wrap the label to 2 lines (no more "Sales (wi…" on a phone); the trend chart got a short amount axis (6k, 1.2L)
- [x] App (2026-12-11): screenshot check of Sale detail and Home (phone / tablet / desktop, light / dark, Bangla / English): the desktop booking items table shows the progress bar and % under the product name (7 columns, no separate progress column, names no longer wrap to 3 lines), `DataTableCard` headers wrap to 2 lines, the deliveries table no longer repeats the quantity for single-product deliveries
- [x] App (2026-12-11): Sale detail: the delivery filter chips (product, date range, sort) are removed, deliveries always show newest first by month; the payments list shows 5 per page with a "1–5 of 7" pager and Previous / Next (`DetailSection` got an optional `footer`). Tests in `sales_test.dart`
- [x] App (2026-12-11): Reports: the phone shows the period chips again (Today · Last 7 days · This month · Last month · …), like tablet and desktop; the "This month ▾" button and its bottom sheet are removed
- [x] App (2026-12-11): Reports phone polish: the Profit / Loss badge and the month card's net amount sit on the right edge; a 4th KPI "Profit margin" (net ÷ sales, "—" with no sales) makes the KPIs a 2×2 grid on a phone; product rows show the share % before the quantity / amount, so the amount is on the right; empty sections show an icon above "Nothing in this period" (`ReportEmpty`). Tests in `reports_test.dart`
- [x] App (2026-12-11): Sale detail: phone / tablet deliveries are a timeline card per month (truck dots on a line, date and amount on one row, one line per product with "N pcs" on the right, note below); the desktop table is unchanged. New string `piecesCount`. Test in `sales_test.dart`
- [x] App (2026-12-11): Sale detail: phone / tablet items are one card with a divider between items (the tablet 2-column item grid is gone); the desktop table is unchanged. Test in `sales_test.dart`
- [x] App (2026-12-11): Reports: the product sales card is now "Product performance": the title and pie icon inside the card, a small donut with the compact total in the middle (`Fmt.moneyCompact`: ₹2.52L, ₹1.2Cr) and a legend beside it (share to one decimal), then one block per product (name and amount, "N sold" and "X% of product revenue", a coloured bar). New strings `productPerformance`, `productUnitsSold`, `productRevenueShare`, `productQuantityShare`. Tests in `reports_test.dart`

### Step 14 · Settings, factory profile, localization
- [ ] API: `GET/PUT /settings/factory`
- [ ] App: add the static logo (provided later) to `assets/` and use it in the header, splash and receipts
- [ ] App: settings screen, factory profile, Appearance (04-UI-UX §8.1 with live preview), language switch
- [ ] Translate all strings to Bengali (`app_bn.arb`), and check layouts with long Bengali text and 1.3× font

### Step 15 · App update system
- [x] API: `app_versions` + `GET /app/version`, `node ace app:release`
- [x] App: check on launch + About screen, optional dialog, forced screen (F18, 2026-11-16)
- [x] Android: APK download with progress + installer (`REQUEST_INSTALL_PACKAGES`, FileProvider), release signing key, `deploy/publish-app.sh`
- [ ] Windows: Inno Setup script (`app/windows/installer/flyash.iss`), EXE download + run + exit
- [x] Web: reload (dialog / forced screen), and `no-cache` headers for `index.html`, `main.dart.js` and the service worker

**Done when:** installing build N and publishing build N+1 updates the app on Android and Windows, and the banner appears on Web.

### Step 16 · Testing, polish & QA
- [x] All backend service tests pass (`node ace test`). Flutter tests pass (`flutter test`)
- [ ] Manual smoke test on Android (real low-end phone), Chrome, Windows, in light and dark mode, EN and BN
- [x] Accessibility pass: contrast, 48 dp targets, screen reader labels, 1.3× text (F19, `a11y_test.dart`)
- [ ] Error states: no internet, 500, 401 mid-session, slow network
- [ ] Performance: list first page < 1.5 s on 4G, no jank while scrolling

### Step 17 · VPS deployment & first release
- [x] VPS (test server `flyash.musaraf.org.in`): Node via nvm, PM2, Nginx, **MySQL 8**, certbot (09-Deployment)
- [x] Production `.env` with real SMTP (a Gmail App Password, `MAIL_MAILER=smtp`) — since 2026-11-16
- [x] Deploy the API (`deploy/deploy.sh`: build, migrations, PM2 reload), users created
- [x] Web build on the same domain, `/downloads` set up (Nginx)
- [ ] Nightly backup cron (DB, 30 days) **and one test restore** — waiting for the owner's go-ahead (manual backups are taken before each deploy)
- [x] Releases with `deploy/publish-app.sh`: APK (64-bit) + web, `node ace app:release`; latest 1.2.4+11 (2026-11-30). Windows installer: not now (APK only)
- [x] Installed on the owner's phone; the real database `flyash` started clean on 2026-11-16 (users, tokens and factory profile kept)

### Step 18 · Raw material purchases ✅
- [x] API: migrations + models for suppliers, raw materials, purchases, items, payments; `PurchaseService.recalculate()`; endpoints ([07-API §13](07-API-Reference.md#13-suppliers-raw-materials--purchases))
- [x] API: net profit = sales − purchases − expenses; dashboard `month_purchases`, `supplier_due`
- [ ] Stop new expenses in the Fly Ash / Cement / Stone Dust categories (no double counting)
- [x] App: Purchases, Suppliers, Raw materials screens; Reports 4th card; dashboard cards; Bengali strings
- [x] Test: partial payments, overpay 422, net profit with purchases

---

## 4. Definition of Done (every step)

1. Works on **Android, Web and Windows** (or is explicitly platform-specific).
2. Matches 03-AppFlow (flows) and 04-UI-UX (visuals), in **light + dark** and at least 2 accents.
3. API responses follow the envelope. Lists are paginated with `page` / `limit`.
4. Money logic has passing tests.
5. No hard-coded colors or strings in the UI (tokens + ARB).
6. Committed to git with a clear message.

## 5. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| XAMPP MariaDB 10.4 vs production 11.4 differences | Use only portable SQL. Run the migrations on a 11.4 instance before going live |
| Android blocks APK install from the app | Explain the "Install unknown apps" permission in the UI before opening it, and keep the download URL as a fallback |
| Gmail SMTP limits or blocks | Use an App Password. Switch to a transactional SMTP provider if the volume grows |
| Money rounding errors | DECIMAL in the DB, strings in JSON, the `decimal` package in Dart, server as the single source of truth |
| Lost data on the VPS | Nightly backups + a monthly restore test + an optional off-site copy |
| Scope creep | New ideas go to the PRD "Later" list and are not added mid-step |
