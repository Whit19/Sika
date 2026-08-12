# Sika Logistics Tracker

Order and load tracking system for Sika USA's concrete admixture distribution network, starting with the Conyers, GA terminal. Replaces a multi-tab Excel workbook with a structured database and a mobile-first app for order entry, dispatching, and load management.

**Status:** Pre-build / discovery phase. Schema and roadmap are drafted; a working session with Sika's dispatcher (and ideally Ops) is scheduled to validate scope before development starts.

## The problem

Sika's Conyers-area admixture distribution currently runs on a multi-tab Excel workbook:

- Sales reps email in orders; a dispatcher manually re-keys them into the sheet.
- Load sheets are built by hand for each truck, balancing multi-compartment capacity, product mix, and cleaning requirements between products.
- Delivery status is tracked by forwarding paperwork over email — there's no live view of where a shipment actually is.
- The workbook already shows the strain: broken formulas, duplicated data across ~19 tabs, and no reliable source of truth.

Discovery conversations with Bob Young (Sika sales rep) surfaced a network that's more complex than the spreadsheet was ever built for — multi-terminal operations, mixed delivery windows, a seasonal third-party-fulfilled product line, and manager-level judgment calls (hot-spot redirects) that leave orders partially fulfilled.

## Goals

- Replace the workbook as the single source of truth for customers, orders, products, trucks, and inventory.
- Let reps submit orders directly instead of emailing them in.
- Give dispatch one live, reliable view instead of spreadsheet formulas that can silently break.
- Surface the ordered-vs-on-hand gap by product so Operations can make raw-material decisions with real numbers.
- Track partial fulfillment and hot-spot redirects as expected, explainable events rather than errors.
- Eventually assist with load-building (compartment/product-cleaning constraints, order age, geographic proximity) and provide live delivery status.

## Roadmap

| Phase | Scope |
|---|---|
| **1 — Replace the workbook** | Core data model live; rep order entry; dispatcher order view; ordered-vs-on-hand rollup for Ops; partial-fulfillment tracking for hot-spot redirects. |
| **2 — Load-building assistant** | Suggested compartment-by-compartment loads based on order age, customer priority, geographic proximity, and product-cleaning constraints. Assistant for the dispatcher, not full automation. |
| **3 — Delivery visibility** | Live shipment status (loaded → in transit → delivered), replacing the email-forwarding trail. Accounts for 24/7 vs. business-hours delivery windows. |
| **4 — Route sequencing & multi-terminal scale** | Extend from Conyers to Haynes City, FL and Stafford, VA; add true route optimization across stops. |

**Recommended pilot scope:** Phases 1–2, Conyers terminal only, focused on multi-stop mixed loads.

## Tech stack

- **Database:** Postgres via [Supabase](https://supabase.com) — chosen over a document store (e.g. Firestore) because the data is genuinely relational (orders → line items → loads → compartments), and Phase 2's load-matching logic needs real joins and aggregate queries. Supabase adds auth, an auto-generated API, and realtime subscriptions on top of plain Postgres.
- **Frontend:** Lightweight PWA (mobile-first) — a rep-facing order entry form and a dispatcher-facing live order/load view.
- **Hosting/auth:** TBD, likely Supabase Auth + a static hosting target for the PWA.

## Data model

Twelve core entities:

- `TERMINALS`, `CUSTOMERS`, `REPS`, `PRODUCTS`
- `ORDERS`, `ORDER_LINE_ITEMS`
- `TRUCKS`, `COMPARTMENTS`, `LOADS`, `LOAD_STOPS`
- `INVENTORY_LEVELS`
- `THIRD_PARTIES` (for seasonal products fulfilled by outside suppliers, e.g. calcium chloride)

Key design notes:

- Orders track `qty_ordered` vs `qty_delivered` per line item to support partial fulfillment (hot-spot redirects, third-party logistics constraints).
- `LOADS` distinguishes `standard` vs `hot_spot` load types and records who initiated the load.
- `ORDER_LINE_ITEMS` carries a `fulfillment_source` (own fleet vs. third party) for products like calcium chloride.
- `INVENTORY_LEVELS` distinguishes regular sellable stock from backup reserve (e.g. Conyers' calcium chloride safety stock).
- `PRODUCTS` flags seasonal items (`is_seasonal`) to support future ramp-up/ramp-down logic without hardcoding it into Phase 1.

_A full ERD will be added here once the schema is finalized post-walkthrough._

## Open questions (pre-build)

- Does the Regional Manager need in-system visibility for hot-spot redirect decisions, or does that stay a phone-call/email judgment call the system just reflects after the fact?
- What does Operations actually reference each morning for raw-material ordering decisions — a live feed, or an informal check? ("Real-time data and traditional performance" per initial discovery — needs clarification.)
- Is a simple "fulfilled by us / fulfilled by third party" flag sufficient for calcium chloride, or does Ops need more granularity from day one?
- Confirm meter-ticket reconciliation workflow with the dispatcher directly.

## Setup

_To be filled in once initial scaffolding is committed._

```bash
# placeholder — Supabase project + schema migration steps go here
```

## Contact

**Built by:** Tom Junker, DataForge LLC — tjunker@dataforge.llc
**Client contact:** Bob Young, Sika USA (Sales Rep)
