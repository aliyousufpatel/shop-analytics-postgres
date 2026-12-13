# shop-analytics-postgres

A small e-commerce database in PostgreSQL 16, built to practise schema design
and analytical SQL against data that behaves like the real thing: customers across Maharashtra cities (Pune, Mumbai, Nagpur, Nashik and more), a few heavy
buyers, many one-time customers, cancellations, refunds and uneven stock.

## What is in here

| Area | Details |
|------|---------|
| Schema | 6 tables, enum status type, CHECK constraints, snapshot pricing on order lines |
| Integrity | Triggers keep stock and order totals correct, restock on cancel |
| API | `place_order(customer, jsonb)` function and `cancel_order(id)` procedure |
| Performance | Foreign key indexes plus a partial index for revenue reports |
| Reporting | A view and a materialized view for monthly revenue |
| Analytics | Window functions, CTEs, cohort retention, RFM, basket lift |
| Tests | Plain SQL assertions, no framework needed |

## Run it

Needs Docker.

```bash
git clone https://github.com/<your-username>/shop-analytics-postgres.git
cd shop-analytics-postgres
make up            # starts Postgres and loads sql/ in order
make test          # runs tests/test_rules.sql
make report Q=queries/04_rfm_segments.sql
make psql          # open a shell on the database
make reset         # throw everything away and rebuild
```

Without Docker, run the files in `sql/` in numeric order with `psql`.

## Layout

```
sql/        schema, indexes, triggers, seed data, views (run in order)
queries/    analytical reports, one question per file
tests/      assertions for the business rules
```

## Schema

```
customers 1--* orders 1--* order_items *--1 products *--1 categories
                 |                                          (self-reference)
                 1
                 *
              payments
```

## Reports

| File | Question it answers |
|------|---------------------|
| `01_monthly_revenue.sql` | How is revenue trending month over month? |
| `02_top_products_per_category.sql` | What are the best sellers in each category? |
| `03_cohort_retention.sql` | Do customers come back after their first order? |
| `04_rfm_segments.sql` | Who are the best and the at-risk customers? |
| `05_bought_together.sql` | Which products are bought together more than chance? |
| `06_stock_cover.sql` | What will run out in the next two weeks? |
| `07_reorder_gap.sql` | How long between repeat orders, by city? |

## Design notes

- `order_items.unit_price` copies the price at purchase time. Changing a
  product's price later never alters old orders.
- Stock cannot go negative. The CHECK constraint on `products.stock` rejects an
  over-sized order and the whole transaction rolls back.
- Revenue only counts `paid`, `shipped` and `delivered` orders. Cancelled,
  refunded and pending orders are excluded everywhere.
- Seed data uses `setseed`, so every run produces the same dataset.
