# 04 · UI/UX Design Brief — FlyAsh Brick Factory Management

| | |
|---|---|
| **Document** | UI/UX Design Brief |
| **Product** | FlyAsh: management software for a fly ash brick factory |
| **Version** | 1.0 |
| **Date** | 2026-11-08 |
| **Status** | Approved for v1. Section 10 matches the v1 scope in 01-PRD |
| **Related docs** | 01-PRD · 02-TRD · 03-AppFlow · 05-Backend-Schema · 06-Implementation-Plan · 07-API-Reference |

---

## 1. Purpose

This brief sets the visual language, interaction patterns, theming system and screen guidelines for the FlyAsh app. Designers and developers should be able to build any screen from this document alone, so the app looks and behaves the same everywhere.

It covers:

- The design direction taken from the reference UI (an HR management mobile app: clean cards, a blue accent, soft pastel stat chips and status pills).
- A **token-based theme system** with **Light / Dark / System** modes and **5 accent color themes**, all switchable at runtime from **Settings → Appearance**.
- The component library and how each component maps from the reference to the brick factory domain.
- Layout, navigation, accessibility, localization and data display rules.

It does not cover business rules, data models or the full feature list. Those go in the PRD (01), the TRD (02) and the Backend Schema (05).

---

## 2. Design Reference and What We Take From It

The reference set has 8 screens: splash, dashboard, employee list, attendance, leave requests, payroll, overtime and side drawer. We keep its **structure and feel** and change the content to fit a brick factory.

| Reference pattern | What we keep | FlyAsh usage |
|---|---|---|
| Full-bleed accent splash with illustration and pill CTA | Accent background, centered logo, white "Get Started" pill | Splash / onboarding with a brick stack and kiln illustration |
| Greeting header (avatar, "Good Morning", name, role, bell) | **Not used** (removed after testing) | Home starts with the hero card; the bell is in the app bar |
| **Hero stat card** (solid accent, big number, trend line) | Same | "Today's Production: 12,400 bricks · ↑ 8% vs yesterday" |
| Row of 4 **pastel KPI chips** (icon in a tinted square, label, number) | Same, 4 per row | Stock ready · Orders pending · Workers present · Dispatch today |
| **Quick Actions** grid (2 columns, icon and label) | Same | Add Production · New Sale · Add Expense · Mark Attendance |
| Search bar with filter button, summary chips, list of avatar rows with a **status pill** and overflow menu | Same | Workers, Customers, Orders, Suppliers lists |
| **Circular progress ring** with a time in the center, Present/Late/Absent tiles, primary action button | Same | Attendance (labour) screen, and the daily production target ring |
| **Segmented tabs** ("My Requests / Team Requests") | Same | "Pending / Completed", "Sales / Purchases" |
| Month selector (‹ October 2025 ›) and summary card with line items | Same | Monthly reports, ledger |
| Status pills (Approved green, Pending amber, Rejected red) | Same semantic colors | Paid / Partial / Due, Delivered / In-transit / Cancelled |
| Bottom navigation (4–5 icons with labels, active tab tinted) | Same | Home · Production · Sales · Stock · More |
| Side drawer with an accent header (avatar, name, role), menu list, help card and red Log Out | Same | Full module menu |

**Design principles**

1. **Glanceable first.** The most important number on each screen sits in the hero card. A factory owner should get the day's status in under 5 seconds.
2. **Calm surfaces, one accent.** Neutral backgrounds, white (or dark) cards, and a single accent color for emphasis and actions. Pastel tints carry meaning and are never decoration only.
3. **Fast data entry.** Supervisors log production and attendance on the floor, often outdoors. Inputs are big, steppers and presets beat free typing, and recent values are remembered.
4. **Consistent status language.** The same color always means the same thing (see 5.3).
5. **Theme-safe by construction.** No hard-coded colors. Every color comes from a token, so all 10 combinations (5 accents × light/dark) work automatically.

---

## 3. Users and Usage Context

> **v1 has multiple users with equal access and no roles** (see 01-PRD §3). The personas below are design guidance for the kinds of people who will use the app.

| Persona | Device | Main tasks | Design implication |
|---|---|---|---|
| **Owner** | Phone, sometimes tablet or desktop | Dashboard, sales, dues, reports | Clear KPIs and charts, read-mostly |
| **Factory Manager** | Phone | Production plan, stock, dispatch, approvals | Quick actions and approval flows |
| **Supervisor / Munshi** | Low to mid-range Android phone, outdoors | Daily production entry, labour attendance, raw material intake | Big touch targets, high contrast, works in sunlight, few steps, offline tolerant |
| **Accountant** | Desktop or tablet, sometimes phone | Sales, payments, expenses, ledger | Dense tables on wide screens, filters, export |

**Environment constraints:** bright sunlight, dust, wet or gloved hands, intermittent network, budget phones (360×640 dp minimum), and users who prefer Bengali.

---

## 4. Brand Identity

- **Name:** FlyAsh (tentative product name; the in-app title and the factory's own name can be configured).
- **Logo concept:** a simple mark of 3 stacked bricks with an ash-cloud or leaf accent, meant to suggest "eco bricks from fly ash". It is drawn in the current accent color, so it follows the selected theme.
- **Tone:** professional, trustworthy, practical. No playful mascots in the core app. Illustrations are allowed on splash, onboarding and empty states only.
- **Illustration style:** flat vector, the accent color plus neutrals (the same style as the reference splash). Subjects: brick stacks, kiln or curing yard, truck, workers in helmets.

---

## 5. Color System

All colors are **semantic tokens**. Components refer to tokens (`color.primary`, `color.surface`), never to hex values. Each token has a light value and a dark value. Contrast ratios below were checked against WCAG 2.1: **AA (4.5:1) for text, 3:1 for icons and large text.**

### 5.1 Neutral tokens (shared by all accent themes)

| Token | Light | Dark | Usage |
|---|---|---|---|
| `background` | `#F5F7FB` | `#0B1120` | App background behind cards |
| `surface` | `#FFFFFF` | `#131B2E` | Cards, sheets, app bar, bottom nav |
| `surfaceVariant` | `#F1F4F9` | `#1A2338` | Search field, input fill, segmented track, list hover |
| `surfaceElevated` | `#FFFFFF` | `#1C2640` | Dialogs, menus, bottom sheets |
| `border` | `#E3E8F0` | `#26314A` | Card borders, dividers, input outlines |
| `textPrimary` | `#0F172A` | `#E2E8F0` | Headings, primary values (16.6:1 / 13.9:1) |
| `textSecondary` | `#475569` | `#94A3B8` | Labels, subtitles (7.6:1 / 6.7:1) |
| `textTertiary` | `#5E6E84` | `#7C8BA1` | Captions, timestamps, placeholders (4.85:1 on the background, 4.75:1 on `surfaceVariant` / 5.0:1) |
| `textDisabled` | `#94A3B8` | `#4B5870` | Disabled text (exempt from contrast rules) |
| `overlay` | `rgba(15,23,42,0.45)` | `rgba(0,0,0,0.60)` | Scrim behind the drawer, dialogs and sheets |
| `shadow` | `rgba(15,23,42,0.06)` | none (use `border` instead) | Card elevation |

### 5.2 Accent color themes (user selectable)

Every theme defines the same 5 tokens. In **light mode** `primary` is a deep tone with white text on top. In **dark mode** `primary` becomes a lighter tone with dark text on top, so buttons and icons stay readable on dark surfaces.

| # | Theme | Mode | `primary` | `onPrimary` | `primaryContainer` | `onPrimaryContainer` | Contrast (onPrimary / primary-on-surface / container) |
|---|---|---|---|---|---|---|---|
| 1 | **Royal Blue** *(matches the reference; the default until 2026-11-16)* | Light | `#1A56F0` | `#FFFFFF` | `#E8EFFF` | `#0B2A80` | 5.8 / 5.4 / 11.0 |
| | | Dark | `#7AA2FF` | `#0B1120` | `#16264D` | `#D6E2FF` | 7.6 / 6.9 / 11.4 |
| 2 | **Brick Terracotta** *(on-brand for bricks)* | Light | `#C2410C` | `#FFFFFF` | `#FDEDE4` | `#6B210A` | 5.2 / 5.2 / 10.0 |
| | | Dark | `#FF9467` | `#0B1120` | `#3D1F14` | `#FFDCCB` | 8.7 / 7.9 / 11.6 |
| 3 | **Emerald Green** *(eco / green bricks)* | Light | `#047857` | `#FFFFFF` | `#E3F6EE` | `#053D2E` | 5.5 / 5.5 / 10.9 |
| | | Dark | `#4ADE9F` | `#0B1120` | `#0F3327` | `#C8F2DE` | 11.0 / 10.0 / 11.3 |
| 4 | **Deep Violet** | Light | `#6D28D9` | `#FFFFFF` | `#F0E9FD` | `#3A1478` | 7.1 / 7.1 / 11.5 |
| | | Dark | `#B394FF` | `#0B1120` | `#2A1C4D` | `#E6DBFF` | 7.7 / 7.0 / 11.6 |
| 5 | **Ash Slate** *(the "fly ash" grey)* | Light | `#475569` | `#FFFFFF` | `#EEF1F5` | `#1E293B` | 7.6 / 7.6 / 12.9 |
| | | Dark | `#A5B4C8` | `#0B1120` | `#232D3D` | `#DCE3EC` | 8.9 / 8.1 / 10.7 |

**Token roles**

- `primary`: primary buttons, active bottom-nav item, links, focused input outline, progress ring arc, selected segmented tab, FAB, the icon square on the hero card.
- `onPrimary`: text and icons placed on `primary`.
- `primaryContainer`: selected chip background, active nav item pill, drawer item highlight, the hero card background in **both modes** (a solid `primary` card was too deep in light mode).
- `onPrimaryContainer`: text and icons on `primaryContainer`.
- **Derived values:** pressed state = `primary` mixed 12% with `textPrimary`; hover = 8% overlay; focus ring = `primary` at 40% alpha, 2 dp.

> **Rule:** Accent themes change **only** these 5 tokens. Neutrals and status colors stay the same in every theme, so status meaning never shifts when the user changes the theme.

### 5.3 Semantic status colors (theme independent)

Used for status pills, KPI chip icons, alerts, toasts and chart highlights. Each has a **foreground** (text/icon) and a **soft background** (pill/chip fill).

| Token | Meaning in FlyAsh | Light fg / bg | Dark fg / bg |
|---|---|---|---|
| `success` | Paid, Delivered, Present, In stock, Approved, Completed | `#15803D` / `#DCFCE7` | `#4ADE80` / `#14301F` |
| `warning` | Pending, Partial payment, Late, Low stock, Curing | `#B45309` / `#FEF3C7` | `#FBBF24` / `#3A2A0C` |
| `error` | Due / Overdue, Rejected, Absent, Out of stock, Cancelled, Breakage | `#B91C1C` / `#FEE2E2` | `#F87171` / `#3B1717` |
| `info` | In transit, Scheduled, Draft, On leave | `#0369A1` / `#E0F2FE` | `#38BDF8` / `#0C2A3D` |
| `neutral` | Inactive, Archived, N/A | `textSecondary` / `surfaceVariant` | same tokens |

All foreground/background pairs pass **AA (4.5:1 or better)** in both modes.

### 5.4 KPI chip tints (decorative categorical)

The reference uses pink, green, amber and blue tinted icon squares in the KPI row. We keep these as **categorical tints**. They tell the 4 chips apart and carry no status meaning.

| Token | Light bg / icon | Dark bg / icon |
|---|---|---|
| `tint.rose` | `#FCE7F3` / `#BE185D` | `#3A1529` / `#F472B6` |
| `tint.green` | `#DCFCE7` / `#15803D` | `#14301F` / `#4ADE80` |
| `tint.amber` | `#FEF3C7` / `#B45309` | `#3A2A0C` / `#FBBF24` |
| `tint.sky` | `#E0F2FE` / `#0369A1` | `#0C2A3D` / `#38BDF8` |

### 5.5 Chart palette

Charts use the current `primary` for the main series. Other series use, in order: `tint.sky` icon, `tint.amber` icon, `tint.rose` icon, `tint.green` icon, `textTertiary`. Gridlines use `border`. Positive deltas use `success` and negative deltas use `error`, always with an arrow (↑/↓) as well, so meaning never depends on color alone.

---

## 6. Typography

| | |
|---|---|
| **Latin font** | **Inter** (Google Fonts, variable). Fallback: system sans |
| **Bengali font** | **Hind Siliguri** (pairs well with Inter). Alternative: Noto Sans Bengali |
| **Numerals** | Inter tabular figures (`tnum`) for all amounts, counts and tables, so columns line up |

Type scale (sp/px; line height in brackets):

| Token | Size / weight | Usage (reference example) |
|---|---|---|
| `display` | 32 / 700 (40) | Hero number ("48", "08:32 AM", "12,400") |
| `h1` | 24 / 700 (32) | Splash title, empty-state title |
| `h2` | 20 / 600 (28) | Screen title in the app bar ("Employees", "Payroll") |
| `h3` | 17 / 600 (24) | Section headers ("Quick Actions", "Today's Attendance") |
| `title` | 15 / 600 (22) | List item primary text, card titles, user name |
| `body` | 14 / 400 (20) | Default text |
| `bodyStrong` | 14 / 600 (20) | Amounts in line items ("EGP 25,000" style) |
| `label` | 13 / 500 (18) | Button text, tabs, chip labels, input labels |
| `caption` | 12 / 400 (16) | Subtitles, dates, KPI chip labels ("On Leave", "Late") |
| `micro` | 11 / 600 (14) | Status pills, bottom-nav labels, badges |

- Bengali text renders about 10% larger visually. Use the same tokens but allow a +2 line height for Bengali.
- **Font size preference** (Appearance setting): Small 0.9× · Default 1.0× · Large 1.15× · Extra Large 1.3×. Layouts must not clip at 1.3×.

---

## 7. Spacing, Shape, Elevation, Iconography, Motion

### 7.1 Spacing (4-pt grid)

`space.1 = 4` · `space.2 = 8` · `space.3 = 12` · `space.4 = 16` · `space.5 = 20` · `space.6 = 24` · `space.8 = 32` · `space.10 = 40`

- Screen side padding: **16** (phone), **24** (tablet), **32** (desktop).
- Card inner padding: **16**. Gap between cards: **12**. Section spacing: **24**.
- KPI chip row: 4 equal columns, 8 gap.

### 7.2 Corner radius

| Token | Value | Usage |
|---|---|---|
| `radius.sm` | 8 | Icon squares in chips, small tags |
| `radius.md` | 12 | Inputs, buttons, list cards, KPI chips |
| `radius.lg` | 16 | Hero card, main cards, bottom sheet top corners |
| `radius.xl` | 24 | Splash illustration card, onboarding |
| `radius.full` | 999 | Status pills, avatars, "Get Started" pill, segmented tab track, FAB |

### 7.3 Elevation

The reference is almost flat. We use **level 0** (border only) for list cards, **level 1** (`0 1 3 shadow`) for hero and summary cards, and **level 2** (`0 8 24 shadow`) for dialogs, menus and sheets. In dark mode there are no shadows: elevation is shown with a lighter surface (`surface` → `surfaceElevated`) and a `border`.

### 7.4 Iconography

- **Set:** Lucide / Phosphor style outline icons, 1.75 px stroke, rounded caps (like the reference).
- **Sizes:** 20 (inline / list), 24 (app bar, bottom nav), 28 (quick actions), 40–48 (empty states).
- Filled variants only for the **active** bottom-nav item.
- Domain icons needed: brick / bricks-stack, factory, kiln / flame, truck, cement bag, sand / pile, droplet (water), scale (weight), hard hat (worker), wallet, receipt, invoice, rupee/taka (configurable currency icon), wrench (machine), chart.

### 7.5 Motion

| Interaction | Spec |
|---|---|
| Screen push / pop | 250 ms, ease-out, slide + fade |
| Bottom sheet / drawer | 300 ms, emphasized decelerate |
| Theme or mode change | 200 ms cross-fade of colors. **No layout jump** |
| Button press | Tappable cards: scale 0.97, 120 ms, plus ripple (`PressScale`) |
| List rows entering | Fade + rise 12 px, 220 ms, 35 ms stagger (first 10 rows) |
| List row → detail | Shared element: the avatar flies to the detail header |
| Progress ring / counters | Animate from 0 on first view, 600 ms |
| **Reduce motion** (OS setting) | Turn off slides and counters; use instant cross-fades only |

---

## 8. Appearance and Theming Feature

### 8.1 Settings → Appearance screen

```
┌──────────────────────────────────────┐
│ ‹  Appearance                        │
├──────────────────────────────────────┤
│  THEME MODE                          │
│  ┌────────┐ ┌────────┐ ┌────────┐    │
│  │ ☀ Light│ │ ☾ Dark │ │ ⚙ System│   │  ← 3 preview tiles, the selected one
│  │ [mini] │ │ [mini] │ │ [split]│    │    gets a primary outline + check
│  └────────┘ └────────┘ └────────┘    │
│                                      │
│  ACCENT COLOR                        │
│   ●     ●     ●     ●     ●          │  ← 5 swatches (44 dp), selected = ring + ✓
│  Blue  Brick Emerald Violet Slate    │
│                                      │
│  FONT SIZE                           │
│  A ───────●──────────── A            │  ← 4 steps: S / Default / L / XL
│                                      │
│  PREVIEW                             │
│  ┌──────────────────────────────┐    │  ← live mini dashboard: hero card,
│  │ Today's Production  12,400   │    │    2 KPI chips, a pill and a button
│  │ [Stock] [Orders]  (Paid)     │    │    rendered with the current tokens
│  │ [ Primary Button ]           │    │
│  └──────────────────────────────┘    │
│                                      │
│  [ Reset to default ]                │  ← text button
└──────────────────────────────────────┘
```

### 8.2 Behaviour rules

1. **Theme mode:** `System` (default) follows the OS setting and updates live when the OS changes. `Light` and `Dark` override it.
2. **Accent color:** default is **Brick Terracotta** (since 2026-11-16; it was Royal Blue). It is first in the picker. Tapping a swatch applies it **instantly** with no confirm and no restart.
3. **Persistence:** theme mode and accent color are **saved to the user's account** (`PUT /auth/preferences` → `users.theme_mode`, `users.accent_color`), so each user sees their own theme on every device. A local copy is cached and restored before the first frame so there is no flash of the wrong theme; after login the account values replace the cache. Font size is saved on the device only. Before login (splash, login screens) the last cached theme is used.
4. **Scope:** the theme applies to the whole app, including the splash, the logo color, charts, the status bar and navigation bar colors, and the system-UI icon brightness.
5. **Splash before preferences load:** use the saved theme if it is cached, otherwise Brick Terracotta / System. The web HTML splash loader also uses Brick.
6. **Printed and PDF output** (invoices, challans, reports) always uses **light mode with the factory's brand color**, not the user's app theme.
7. **Quick toggle:** the side drawer has a small sun/moon icon button next to the user's name to switch Light/Dark without opening Settings.

### 8.3 Implementation rules for developers

- Define one `ThemeTokens` object per (mode × accent) = **10 combinations**, generated from §5 neutrals + §5.2 accent + §5.3 status.
- Components read tokens only. **Lint rule / code review check:** no hex literals or framework default colors in screen or component code.
- Expose the tokens through the framework's theme provider (for example `ThemeData` + `ThemeExtension` in Flutter, or CSS custom properties on `:root[data-theme][data-accent]` on the web).
- Every new component must be checked in **all 10 combinations** before merge (a widget gallery / Storybook page renders them side by side).

---

## 9. Component Library

Each component lists its anatomy, its variants and the reference screen it comes from.

### 9.1 App bars

- **Home** (Dashboard): the standard app bar with ☰, the title and trailing actions: language, appearance and the bell. There is **no greeting header** (no avatar, name, factory or date line); the page starts with the hero card.
- **App-bar popovers:** language and appearance open a small popover under their icon (not a default dropdown), kept 16 px away from the screen edges.
- **Status bar:** the system status bar is black with light icons on every screen, in both modes.
- **Standard app bar:** back chevron ‹, title (`h2`), up to 2 trailing actions (calendar, ⊕ add, filter). Surface color, no shadow; a bottom `border` shows only after scrolling.

### 9.2 Hero stat card

- `radius.lg`, padding 20, background `primaryContainer` with a thin `primary` (18% alpha) border, text in `onPrimaryContainer`, in both modes.
- Label (`caption`), value (`display`, counts up) and caption on the left. The 40 dp `primary` icon square sits **top right**; when tappable an arrow → sits **bottom right**. No icon on the left.
- One hero card per screen at most. Used on Home (Today's Sales) and Expenses (Spent).
- While loading it shows a skeleton of the same size.

### 9.3 KPI chip

- Equal-width tile, `radius.md`, `surface` with a `border`. The label (`caption`, `textSecondary`) and value (`h3`, `textPrimary`) are on the **left**; a 32 dp tinted icon square (`tint.*`, `radius.sm`) is on the **right**. The same tile is used for the stat cards on the customer and labour detail pages. While loading it shows a skeleton.
- Layout: 4 per row on phone (2×2 if Font size is XL), up to 6 per row on tablet.
- Narrow tile (under 150 dp wide, e.g. 3 in a row on a 360 dp phone): the icon square is hidden and the label may wrap to 2 lines (space for 2 lines is always kept, so tiles in a row line up), so labels like "Sales (with tax)" are not cut off.

### 9.4 Quick action tile

- Like app icons on a phone's home screen: 4 in a row, each a 56 dp rounded square (16 radius) in its own tint (`tint.sky`, `tint.rose`, `tint.green`, `tint.amber`, the KPI tints) with a 26 dp icon, the label (`caption`, 2 lines max) centred below.
- Pressed: the tile squashes (0.94) with a ripple.

### 9.5 Search and filter bar

- Search field: `surfaceVariant` fill, `radius.md`, height 44, search icon, placeholder "Search workers…".
- Filter button: 44×44, `radius.md`. A small `primary` dot appears when filters are active.
- Filters open in a **bottom sheet** (date range, status chips, sort). Expenses: the period and category filters are in this sheet, not in a chip row on the page.

### 9.6 Summary stat strip

The row under the search bar on list screens (for example "Total 48 · Active 45 · On leave 3"). It has 3 small cards, each with a colored dot (status color), a caption and a value.

### 9.7 List item (entity row)

```
[Avatar/Icon 40]  Title (title)                    (Status pill)
                  Subtitle (caption, secondary)
                  Meta (caption, tertiary)                  Amount/time
```

- **Flat rows:** no card, no border and no background of their own; rows sit on the page, split by thin lines, and line up with the search field. Lists inside a detail page (a customer's sales, a sale's payments) use the same row style.
- The leading element is an **avatar** (people), a **tinted icon square** (orders, materials, expenses) or a **date block**.
- **Tap** opens the item. **Long press** opens the action menu: a compact WhatsApp-style popup next to the row (192–240 dp wide, 48 dp rows; 56 dp only when a disabled-item hint needs a second line) with 20 dp icon + 14 sp label items in groups split by dividers (for example View · Edit | Deactivate | Delete, destructive in `error`). Rows have no ⋮ button.
- Rows inside a detail page show the subtitle on up to 2 lines. When it is cut off, a tap opens the row (it grows with a short slide, `Motion.base`) to show the full text, and the next tap closes it. Rows whose text fits are not tappable. Long press still opens the menu.
- Detail pages: ✏ Edit in the app bar, other actions in the app bar's ⋮ menu (the same popup).
- Endless scroll with a footer spinner; no "Showing x of y" line.

### 9.8 Status pill

`radius.full`, height 22, horizontal padding 10, `micro` text, `status.bg` fill and `status.fg` text. Optional 6 dp leading dot. The **text is always present**; color is never the only signal.

### 9.9 Segmented tabs

A full-width track (`surfaceVariant`, `radius.full`, height 44) with 2–3 segments. The selected segment is a `surface` pill with level 1 elevation and `primary` text; the others use `textSecondary`. On a tap **one pill slides** to the new segment (220 ms, ease-in-out) while the label colours cross-fade; it stays `surface` the whole way (never fades through a dark colour). Each whole segment is tappable. With "Reduce motion" it moves at once. Used by Sales (All / Instant / Booking) and the sale form (Instant / Booking). The app has no Material tab bars.
Alternative: an underline tab style for 3 or more tabs (as in the reference's "My Overtime / Team Overtime").

### 9.10 Period selector

`‹  October 2026  ›` centered in a `surface` card, with a tappable label that opens a month/date picker. Variants: Day / Week / Month / Custom range.

### 9.11 Progress ring

A 160 dp ring with a 10 dp stroke: `primary` arc on a `surfaceVariant` track. The center holds a status dot and label, the main value (`display`) and a sub-caption.
FlyAsh uses: **production vs. daily target** ("9,300 / 12,000 bricks · 78%"), attendance clock-in, and the kiln/curing cycle progress.

### 9.12 Line-item summary card

As in the reference Payroll card: rows of icon + label + right-aligned amount (`bodyStrong`, tabular), a divider, then a total row (`title`, bold). Deductions are shown in `error` with "−".
Used for invoice totals, daily cash summary and production cost breakdown.

### 9.13 Buttons

| Variant | Style | Usage |
|---|---|---|
| Primary | `primary` fill, `onPrimary` text, height 48, `radius.md`, full width on mobile forms | Main action (Save, Clock Out, View Payslip) |
| Secondary | `primaryContainer` fill, `onPrimaryContainer` text | Second action |
| Outline | `border` outline, `textPrimary` | Cancel, filters |
| Text | No fill, `primary` text | "View all", "Reset" |
| Destructive | `error` fill, white text (only inside confirm dialogs) | Delete, Cancel order |
| Pill CTA | White fill, `primary` text, `radius.full` | Splash "Get Started →" |
| FAB | 56 dp, `primary`, ⊕ icon | Add on list screens (alternative to ⊕ in the app bar; pick one per screen) |

States: default, pressed, focused (ring), disabled (38% opacity), loading (spinner replaces the label, width stays the same).

### 9.14 Form inputs

- Text field: label above (`label`), field height 48, `surface` with a `border` (or `surfaceVariant` fill), `radius.md`. Focus: 2 dp `primary` border. Error: `error` border and helper text below.
- **Number stepper** (− value +) for brick counts, bags and trips, with large ± targets (48 dp).
- **Quick-fill chips** under number fields (for example "1,000 · 2,000 · 5,000").
- Dropdown / searchable select (bottom sheet on mobile), date picker, toggle switch, radio cards, and an amount field with the currency prefix.
- Required fields are marked with `*`. Validate on blur and on submit; never block typing.
- The keyboard type matches the field (numeric for quantities and phone numbers).

### 9.15 Feedback and states

| State | Pattern |
|---|---|
| Loading (first load) | Skeleton shimmer in the screen's shape (no full-screen spinners): list skeleton (search box + rows, a table on desktop), detail skeleton and form skeleton |
| Loading (refresh) | Pull-to-refresh indicator in `primary` on a `surfaceElevated` circle with a clear shadow (elevation 6, 35 % black), on lists, detail pages and Home. A reload after a change happens silently: the rows stay and are swapped in place |
| Optimistic change | Deactivate / delete / attendance show their result at once (pill changes, row disappears). On failure the old state comes back with a snackbar carrying the server's message |
| Empty | Illustration (48–120 dp), `h3` title, one-line hint, primary action ("No sales yet · Create first sale") |
| Empty (inside a page section) | `EmptyCard`: a card with a 36 dp round `surfaceVariant` icon (18 dp, `textTertiary`) and one line of text. Used by Sale detail Payments (payments icon) / Deliveries (truck icon) and Home "No sales yet" (receipt icon) |
| Error | Inline card with an `error` icon, a message and a "Retry" button |
| Offline | Thin `warning` banner at the top: "Offline: changes will sync when connected". Unsynced records show a small cloud-off icon |
| Success | Toast / snackbar at the bottom, 3 s, with an optional "Undo". Phones: full width with side margins. Tablet/desktop (≥ 600 px): max **400 px** wide, centered. A new message replaces the visible one (no queue) |
| Destructive confirm | Compact dialog (15 px title, 40 px buttons). Deletes: "Keep this" (outline) + "Yes, delete" (red). The dialog waits for the server: both buttons off and a spinner next to "Yes, delete"; deleted → closes; refused → the server message in red in the dialog and a toast, dialog stays open. Older wording: Cancel (outline) + Delete (destructive) |
| Badge | Red dot or count on the bell and nav icons |

### 9.16 Navigation components

- **Bottom navigation** (phone): 4 items (Home, Sales, Attendance, Expenses), 24 dp icons with `micro` labels. Active: filled icon, `primary` color, and a `primaryContainer` pill behind the icon. Inactive: `textTertiary`. Height 64 plus the safe area.
- **Swipe pager** (phone and tablet): the 4 bottom-bar sections sit side by side; a horizontal swipe on a section's first screen moves to the next one and the bar follows. Neighbouring sections are built ahead, so their content (not a skeleton) shows during the drag. A tap slides with 280 ms ease-out (instant with "Reduce motion").
- **Back button:** closes the drawer / dialog / sheet / menu on top before changing the page (Android and the browser's back button alike).
- **Side drawer** (opened from the ☰ button on the left of the app bar, or by swiping): header block (`primary` background in light mode, `primaryContainer` in dark) with avatar 48, name, role › and the theme toggle. Then the module menu list (icon 20 + `body`); the active item gets a `primaryContainer` pill. A **"Need help? Contact support"** card sits at the bottom, with **Log Out** in `error`.
- **Navigation rail** (tablet ≥ 600 dp) and **persistent sidebar** (desktop ≥ 1024 dp) replace the bottom nav and drawer.

---

## 10. Information Architecture and Screens (v1)

> Matches the v1 scope in **01-PRD**. Detailed screen-to-screen flows are in **03-AppFlow**.
>
**Purchases:** Purchases (list with Total · Paid · Due chips, form, detail with payments), Suppliers and Raw materials screens follow the Sales screen patterns ([03-AppFlow](03-AppFlow.md) §8.1).

### 10.1 Navigation map

```
Bottom nav:  Home │ Sales │ Attendance │ Expenses      (☰ in the app bar opens the drawer)

Drawer (☰):
  Dashboard · Sales · Customers · Products
  Labours (labour list only) · Attendance · Expenses · Reports
  Users
  Settings (My profile · Factory profile · Appearance · Language · Password · About & Updates)
```

### 10.2 Screen briefs

| Screen | Key composition |
|---|---|
| **Splash** | Two stages that look like one. **Android launch screen** (before Flutter starts, `flutter_native_splash`): `background` colour (#F5F7FB light / #0B1120 dark, never plain black or white) with the logo in the centre (Android 12+: the system icon style). **App splash page** (`/splash`, while the session is checked): the same background and the logo in the exact centre at 112 dp, with "FlyAsh", the tagline and a loader below it. Web: the HTML splash in `web/index.html` |
| **Login** | Logo, phone/email + password, primary "Sign in", text button **"Forgot password?"** under the password field, language switch (EN / বাংলা) at the top right |
| **Forgot password: email** | Back ‹, title "Forgot password", hint "Enter the email linked to your account", email field, primary "Send OTP". Then a neutral message: "If this email is registered, an OTP has been sent". Footer hint: "No email? Ask another user to reset your password" |
| **Forgot password: verify OTP** | Back ‹, title "Verify OTP", "OTP sent to r•••@gmail.com", **6 separate OTP boxes** (auto-advance, paste support, numeric keyboard, auto-submit on the 6th digit), primary "Verify", "Resend OTP in 0:59" countdown that turns into a text button. Wrong OTP → boxes shake + `error` text "Wrong OTP · 4 tries left" |
| **Forgot password: new password** | Title "Set new password", new password + confirm (show/hide eye), live rule hint "At least 6 characters", primary "Reset password". Back ‹ asks "Cancel password reset?". Success → toast "Password changed. Please log in" → Login. Expired token → dialog "Session expired, please start again" → Email screen |
| **Dashboard (Home)** | Hero card *Today's Sales* (₹ amount, number of sales) → KPI row (Total due · Deliveries today · Present today · Month expenses) → Quick actions (New Sale · New Booking · Attendance · Add Expense) → recent sales list |
| **Sales list** | Segmented: *All / Instant / Booking*. Search + filter sheet (date range, status). Row: customer initials avatar, name, invoice no. + date, ₹ total, pill (*Paid* `success` / *Partial* `warning` / *Due* `error` / *Booked* `info` / *Cancelled* `neutral`). FAB "New Sale" |
| **New / Edit Sale (form)** | Type toggle (Instant / Booking) → customer picker (search sheet with "+ New customer" inline) → item cards (product select, quantity stepper, price pre-filled and editable) + "Add item" → transport, discount and tax % → payment received + method → **sticky summary bar** (Total · Due) + primary "Save". Booking has no planned-delivery fields; delivery details are entered later. |
| **Sale detail** | Responsive (2026-12-11). The invoice no. is only the app-bar title. **Overview card**: type · status · payment pills, sale date, delivered-on, notes (no "Entered by"). **Customer card** (compact): initials avatar, name, phone, address; tap → customer page; Call / WhatsApp are icon buttons with tooltips (only with a phone). **Delivery progress** (non-cancelled booking): one overall bar by value (capped per item, safe at ₹0), "N% delivered" (shows 99% until really complete), "₹X pending". **Items (n)**: on phone / tablet all items sit in one card, split by horizontal dividers; each item shows product icon, name (wraps), qty × price, line total; on a booking also Ordered / Delivered / Remaining, a 6 dp bar (accent, `success` when complete, `surfaceVariant` track, same value for screen readers), "N% delivered" or ✓ "Fully delivered", and "₹X pending" (Bangla "ডেলিভারি বাকি", not "বাকি"). Money never ellipsizes (scales down). Instant sales show only qty × price and total. **Summary card** (unchanged): subtotal, transport, discount, tax, **total**; on a booking value delivered / value to deliver; paid; "Advance left (not delivered yet)" in `info` or "Due for delivered goods" in `error`; **due** in `error`. → **Payments (n)**: a **+** icon button (tooltip "Add payment") right of the header while there is a due and the sale is not cancelled; an empty state with a round payments icon; 5 per page; with more than 5 a pager under the list shows "1–5 of 7" with Previous / Next icon buttons (the page stays valid after a delete) → **Deliveries (n)**: a **+** icon button (tooltip "Add delivery") right of the header while Booked (it opens the Add delivery sheet; there is no Add delivery button under the list any more); no filter chips, newest first; on phone / tablet one card per month (month label in caps on top) with a timeline: a round green truck dot per delivery joined by a vertical line, the date (bold) left and the amount (bold) right, then one line per product (name left, quantity as "300 pcs" / "৩০০ পিস" right), the note under it, a divider between deliveries; long press = delete on any non-cancelled booking (also delivered/closed, which reopens it as Booked), an empty state with a round truck icon. **Layouts**: phone (< 600, max 720) overview → customer → progress → items → summary → payments → deliveries; tablet (600–1023, max 1000) overview | customer side by side, items in the same single divided card; desktop (≥ 1024, max 1280) a KPI row (total, paid, due, to deliver) then a main column (progress, items table, payments, deliveries table with a ⋮ delete per row; the booking items table shows each product's bar and % under its name, the deliveries table shows only the product name when a delivery has one item since quantity has its own column, and table headers wrap to 2 lines instead of ellipsizing) and a side column (customer, summary, an Actions card: Add payment · Add delivery · Close booking, same conditions as the menu). Payment and delivery rows do not show who entered them. App bar: ✏ Edit · ⋮ → Add payment · Add delivery · Close booking (when it has deliveries) · Share receipt · Print receipt · Cancel booking · Delete |
| **Receipt PDF** | A4, always light, owner's accent colour: **centred header** — logo beside the factory name, then address, phone · email and "GSTIN: …" (when set), each centred · accent rule · "Receipt" (left) with invoice no. and sale type (right) · thin rule · Bill to (customer, phone, address) and Deliver to · sale / delivered date and status (due or cancelled in red) · items table (#, product, quantity, rate, amount) · payments (left) and totals (right: subtotal, transport, discount, tax, **total**, paid, **due** boxed, red when > 0) · note · thank-you line · "Generated on …" footer, page numbers when 2+ pages. Money with 2 decimals. In the app language |
| **Customers** | Search (with ✕), "Has due" chip. Row: initials avatar, name, phone ("-" when none), due ₹ on the right (`error` when > 0); no address. Detail: contact card, stat cards 2 × 2 (Purchases · Paid · Due · Sales), "Sales" title with a divider, sales list. ⋮ is the standard action menu |
| **Products** | List rows: tinted brick icon, name, price. Inactive products are dimmed with an "Inactive" pill. Detail (read only): icon, name, price, status pill, notes; ✏ Edit · ⋮ → Deactivate / Activate · Delete. Form: name, price, notes (no unit, no cost) |
| **Labours** | Search. Row: avatar, name, phone and on the right a *Present / Absent* pill for today; no money (wages are paid outside the app). Detail: contact info and the attendance month (calendar with present days). Form: name, phone, address, joining date |
| **Attendance** | Adapted from the reference: date selector (‹ Today, 08 Nov ›, future dates disabled) → count line ("12 present · 5 absent") → search → flat list: name and a **switch per labour** (on = Present, off = Absent). Each switch saves at once: no half day, no "Mark all present", no Save button |
| **Expenses** | "Spent" hero (total for the filter) → search + filter button (sheet: period, category) → expense rows (category icon, note, date, ₹) → FAB "Add expense". Form: date, category as free text with suggestion chips (one compact row, height 32, scrolls sideways; mouse drag on desktop), amount, note |
| **Reports** | One screen: **Net profit** (app bar title "Reports", like the sidebar), built from the Home pieces (`AppCard`, `KpiChip`, tokens, `kpiTintColors`), no new colours or fonts. **Period:** on every width the 7 presets are chips that wrap to more lines on a phone (Today · Last 7 days · This month · Last month · Last 3 months · This year · Custom); no bottom sheet. Under it the dates (+ "Updating…") and an **Export** text button (PDF / Excel), disabled while loading, stale or on error. **Summary:** a large net profit card with a badge Profit (success) / Loss (error) / Break-even (neutral, icon + text, not colour alone) pinned to the card's right edge → 4 KPI chips Sales (with tax) · Purchases · Expenses · Profit margin (net ÷ sales, "—" when nothing was sold), a 2×2 grid on a phone → a **Comparison** card with three horizontal bars (sky / rose / amber tints). From 1024 dp the net card and chips sit left, the comparison right. **Product performance:** one card, the title with a pie icon on the right → Revenue / Quantity tabs → a small donut of the top 5 products + Others (grey) with the compact total in the middle (₹48,500 · ₹2.52L · ₹1.2Cr, caption "Product sales"; Quantity mode shows only the caption since units are mixed) and a legend beside it (dot · name · share to one decimal, "Others · N" when needed; under the donut below 300 dp) → a divider → one block per product: bold name and amount, "N sold" and "X% of product revenue" (or "of quantity sold"), and a thin bar in the product's colour; donut and list sit side by side from 1024 dp; a mixed-units note in Quantity mode; no donut when nothing was sold. **Monthly trend:** Net profit · Sales · Purchases · Expenses chips → one bar chart card (losses in the error colour under a zero line) with a short amount axis on the left (950 · 6.5k · 1.2L · 3Cr). **By month:** newest first, a card per month on phone / tablet (month left, net amount pinned right; headers shrink or ellipsize at 2× text), a table on desktop. **Loading:** first load shows each section with placeholders of the loaded size (`SkeletonLine`, `SkeletonBox`), so nothing moves; only content can shift (e.g. a long product name wrapping to two lines). **Empty:** "Nothing in this period" sits under a round icon that fits the section (donut, product box, bar chart, calendar). Later loads keep the old numbers at 55 % opacity with a thin progress bar (none with reduced motion). Note: the shared `SkeletonTable` does not match `DataTableCard` exactly (different padding and column flex), so the month table builds its own placeholder rows from the real table instead |
| **Users** | Search (with ✕). Row like a customer row: avatar, name, phone ("-" when none), "Inactive" pill only when deactivated; no last login (also not in the desktop table). Detail: ✏ and ⋮ (Reset password · Deactivate) in the app bar |
| **My Profile** | Avatar with initials, name, phone, email, last login → "Edit profile" (name, phone, email) and "Change password" (old + new + confirm) |
| **Settings** | Groups: My profile · Factory profile · Appearance (§8.1) · Language · Change password · About & Updates (version, "Check for updates") · Logout |
| **Update dialog / screen** | Optional: dialog "Update available" with version, release notes, a one-line Android install hint, "Later" / "Update now" ("Reload" on the web); while downloading a 6 px progress bar with "Downloading… 42%" and "Cancel"; on failure a red line and "Retry". Forced: full-screen page (no back) with a round `primaryContainer` icon, "Update required", a short reason, a version + notes card, the hint, and one full-width "Update" button |

---

## 11. Layout and Responsiveness

| Breakpoint | Width | Navigation | Grid |
|---|---|---|---|
| Compact (phone) | < 600 dp | Bottom nav + drawer | 4 columns, 16 margin |
| Medium (tablet) | 600–1023 dp | Navigation rail (+ drawer for the full menu) | 8 columns, 24 margin; list-detail split view on lists |
| Expanded (desktop / web) | ≥ 1024 dp | Persistent sidebar (240 dp, collapsible to 72) | 12 columns, 32 margin, content max-width 1280 |

- Lists turn into **data tables** on expanded layouts (sortable columns, sticky header, row actions on hover).
- Dashboard: KPI row goes from 4 → 6 columns; Quick actions and the summary card sit side by side.
- Forms: single column, max-width 560, centered, on tablet and desktop.
- Respect safe areas (notch, gesture bar). Phone layouts are portrait only; tablet and desktop work in both orientations.

---

## 12. Data Display Conventions

| Data | Format |
|---|---|
| Brick counts | Thousands separators, no decimals: `12,400 pcs`. Large numbers abbreviated only in KPI chips: `1.2 L` / `12.4K` (style follows the locale setting) |
| Currency | **₹** with Indian grouping (`₹1,00,000`). Right-aligned, tabular figures, 0 decimals in lists and 2 on receipts |
| Weights / volumes | `tonnes` (2 decimals), `bags`, `cft`, `trips`. The unit is always shown |
| Dates | `08 Nov 2026` in lists, `Today` / `Yesterday` for recent items. Time `08:32 AM` (12-hour by default) |
| Deltas | `↑ 8%` in `success` / `↓ 3%` in `error`, always with the arrow |
| Phone numbers | Tap to call; a WhatsApp action where relevant |
| Empty values | Show `—`, never a blank |

---

## 13. Accessibility and Localization

**Accessibility**

- Every text and icon pair meets **WCAG 2.1 AA** in all 10 theme combinations (verified in §5).
- Touch targets **≥ 48×48 dp** (≥ 56 for the main floor-entry actions: steppers, Save, attendance toggles). Checked by `test/features/a11y_test.dart` (Flutter's tap-target, label and text-contrast guidelines on every main screen, light and dark, plus no overflow at 1.3× text). Segmented tabs are 48 dp high (the pill is drawn 4 dp inside); compact chips keep a 48 dp tap height; the app bar avatar and language buttons are 48 dp; info rows (label + value) are 48 dp and copy the value on long press.
- **Status bar:** always black with light icons. Android 15+ draws apps edge to edge and ignores `statusBarColor`, so the app paints a black strip behind the status bar itself (`app.dart`).
- Status is never shown by color alone. Pills always have text, and charts have labels and arrows.
- Screen-reader labels on all icon-only buttons (bell, filter, ⊕, ⋮, theme toggle).
- Dynamic text up to 1.3× without clipping or overlap; scrolling is preferred over truncation for important values.
- Visible focus rings for keyboard use on desktop.
- Reduce motion is respected (§7.5).

**Localization**

- Languages at launch: **English** and **বাংলা (Bengali)**. The language is switchable in Settings and on the Login screen, independent of the theme. Once logged in, the choice is saved to the user's account.
- All strings live in resource files. No text inside images.
- Plan for Bengali strings being about 20–30% longer: buttons grow in width, and labels wrap to 2 lines rather than truncating.
- Number display: Latin digits by default, with an optional Bengali digits (০১২৩…) setting. *(To be confirmed.)*

---

## 14. Design terms and principles checklist

Where each term is handled in the app. "Platform" = Flutter does it by itself; "n/a" = honestly not applicable.

### 14.1 Design terms

| # | Term | In FlyAsh |
|---|---|---|
| 1 | Kerning | Font kerning pairs (Inter, Hind Siliguri) are always on (platform) |
| 2 | Optical centre | Dialogs sit a little above the middle (`DialogThemeData.alignment (0, −0.12)`) |
| 3 | Tabular numbers | `AppTypography.tabular` on every amount, date and count |
| 4 | Layout shift | Skeletons have the shape and size of the content; hero / KPI cards keep their size while loading; background reloads swap rows in place |
| 5 | Tracking | `display −0.5`, `h1 −0.3`, `h2 −0.2`, `micro +0.3`, body 0 (`AppTypography._style`) |
| 6 | Optimistic update | Status changes, deletes, payments, attendance (02-TRD §7.5) |
| 7 | x-height | Inter (tall x-height) for small sizes; Hind Siliguri as the Bengali fallback at the same sizes |
| 8 | Touch target | Every control is at least 48 dp; small chips (32 dp drawn) keep a 48 dp hit area |
| 9 | Leading | Fixed line heights per style (body 14/20, title 15/22 …) |
| 10 | Origin-aware animation | Row menus open from the pressed row; ⋮ menus from their button; the avatar flies from its own row (see 20). App-bar popovers open under their icon but without a grow animation (platform `MenuAnchor`) |
| 11 | OKLCH | Avatar colours are generated in OKLCH (`core/theme/oklch.dart`): same lightness and chroma for every hue, so white text has the same contrast on all. Theme tokens stay as fixed hex values |
| 12 | Widow | n/a in Flutter (no balanced wrapping); titles are kept to one line with ellipsis, messages are short |
| 13 | Safe area | `SafeArea` in page bodies, sheets and the shell |
| 14 | Stagger | List rows fade in and rise 12 px, each 35 ms after the one before (first 10 rows; `StaggeredEntrance`) |
| 15 | Line length | Forms max 560 px, detail pages 720 px, lists 1200 px |
| 16 | Affordance | Switches, FAB, chevrons, pencil icons, disabled states faded, pressed cards squash |
| 17 | Combobox | Expense category (type or pick a chip), customer / product search pickers |
| 18 | Interruptible animation | All motion uses implicit animations or controllers that continue from the current value (press, switches, segmented-tab pill, theme change, page transitions with back gesture) |
| 19 | Progressive disclosure | Filters in a sheet, actions in ⋮ / long-press menus, optional fields last |
| 19b | Page change | Every page change is a quick cross-fade (≈210 ms, ease-out); the page underneath is never faded, so the app bar looks like one bar whose title and buttons update, and no background flashes (`AppPageTransitionsBuilder`) |
| 20 | Shared element transition | The avatar / product icon flies from the list row to the detail header (`Hero`, tags `product-<id>`, `customer-<id>`, `labour-<id>`, `user-<id>`); the detail page shows the row's data at once, then refreshes |

### 14.2 UX and animation principles

| # | Principle | In FlyAsh |
|---|---|---|
| 1 | Squash & stretch | Tappable cards scale to 0.97 while pressed (`PressScale`) |
| 2 | Anticipation | The press squash comes before the page change; confirm dialogs before destructive actions |
| 3 | Staging | One hero card and one primary button per screen |
| 4 | Pose to pose | Clear states: skeleton → content → empty / error |
| 5 | Follow through | Rows settle with an ease-out; Material ink ripples finish after release |
| 6 | Slow in & slow out | `Motion.standard` (easeInOutCubic), `Motion.enter` (easeOutCubic) |
| 7 | Arcs | The shared-element avatar moves on an arc (`MaterialRectArcTween`, platform) |
| 8 | Secondary action | A light haptic tick with the attendance switch; a strong one when an optimistic delete is undone; snackbar with the result |
| 9 | Snappy timing | 120 ms press, 220 ms enter, 35 ms stagger step (`Motion`) |
| 10 | Exaggerated feedback | A refused change snaps back (switch, deleted row) with a strong haptic and a message; destructive buttons in red. (The OTP shake from §10 is not built yet) |
| 11 | Solid drawing | Consistent elevation levels and borders (§7.3); n/a for 3D |
| 12 | Appeal | Theme accents, coloured avatars, tinted KPI icons |
| 13 | Fitts's law | FAB and primary buttons are large and near the thumb; a whole attendance row flips its switch |
| 14 | Bigger hit areas | See touch target (48 dp) |
| 15 | Hick's law | 4 bottom-nav items; filters and rare actions are tucked away; menus are grouped |
| 16 | Miller's law | Drawer in 3 groups, 4 KPI cards, forms of 3–6 fields |
| 17 | Doherty threshold | Under 400 ms to respond: 60 s cache, optimistic updates, instant detail from the row, skeletons |
| 18 | Postel's law | Phone accepts `+91`, spaces, dashes and a leading 0 (app and API); money accepts `1500` or `"1500.50"`; category text is tidied |
| 19 | Jakob's law | Familiar patterns: bottom nav, FAB, pull to refresh, long-press menu, swipe-back, swipe between tabs (WhatsApp) |
| 20 | Frequency of use | The 4 most used sections are in the bottom nav; category chips are sorted by most used |

"Reduce motion" in the system settings turns off the press squash and the stagger.

## 15. Decisions (settled)

| Topic | Decision |
|---|---|
| Platforms | **Android + Web + Windows** in v1 (iOS/macOS in Phase 2) |
| Currency | **₹ INR**, Indian grouping (`₹1,00,000`) |
| Users | **Multiple users, all equal (no roles).** No sign-up: the first user is created on the server, and users add other users |
| Theme sync | Theme mode and accent color saved to the user's account (`users.theme_mode`, `users.accent_color`); font size per device |
| Language sync | Saved to the user's account (`users.locale`), so it follows the user to every device |
| Factory branding | The factory name from Settings and a **static logo bundled in the app** appear in the app header and on receipts. No images are uploaded or stored on the server |
| Offline | Online only in v1. Offline entry in Phase 2 |
| Bengali digits | Not in v1 (Latin digits) |

---

## 16. Deliverables Checklist (design phase)

- [ ] Token file: 10 theme combinations (JSON / Dart / CSS) generated from §5
- [ ] Component gallery covering every §9 component in all 10 combinations
- [ ] Hi-fi mockups: Splash, Login, Dashboard, Sales list, New Sale, Sale detail, Customers, Labours, Attendance, Expenses, Reports, Settings → Appearance, Update dialog (light and dark, Royal Blue + one other accent)
- [ ] Icon set (outline + filled active), including the domain icons in §7.4
- [ ] Illustrations: splash, 3 onboarding pages, 6 empty states
- [ ] App icon and logo in each accent color
