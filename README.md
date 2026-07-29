# E-Commerce Sales & Customer Analytics

An end-to-end data analytics project examining customer purchasing behavior,
retention, and revenue performance across an 18-month synthetic Indian
e-commerce dataset. Covers SQL analysis, DAX modeling, and a 3-page
interactive Power BI dashboard.

---

## Screenshots

### Overview

![Overview](Overview.png)

Core KPIs (Net Revenue, Orders, AOV, Return Rate, Active Customers), monthly
revenue trend, category mix, order status breakdown, and revenue by state —
all responsive to synced Date Range and Customer Tier slicers.

### Products & Customers

![Products & Customers](Page2.png)

Top 3 products per category, category revenue trend over time,
customer spend-tier segmentation (Platinum/Gold/Silver/Bronze), and payment
method mix.

### Cohort Retention

![Cohort Retention](cohort.png)

A month-by-month retention heatmap tracking what % of each month's new
customers were still buying N months later, plus an averaged retention curve
across all cohorts and cohort size context.

---

## What This Project Covers

- **SQL analysis** — CTEs, window functions (`RANK`, `LAG`/`LEAD`, running
  totals, moving averages), self-joins and
  CASE-based bucketing.
- **A MySQL `VIEW` for cohort retention** — computed directly in the database
  rather than in DAX, since the month-by-month cohort math is far cleaner to
  express in SQL than to replicate with DAX's row-context workarounds.
- **Customer spend segmentation** — a tiering model (Platinum/Gold/Silver/
  Bronze) built independently in both SQL (`CASE WHEN`) and DAX
  (`SWITCH(TRUE(), ...)`), cross-checked against each other.
- **A 3-page interactive Power BI dashboard** — Overview, Products &
  Customers, Cohort Retention — with custom DAX measures (`SUMX` +
  `RELATED()`, `CALCULATE`, `RANKX`), slicers, and a custom
  low-contrast report theme.

## Key Findings

- **Electronics dominates revenue at ~59% of the total**, despite not being
  the largest product category by catalog size — high average order values
  (laptops, headphones, tablets) outweigh raw transaction volume from
  categories like Fashion or Home & Kitchen.
- **Retention drops sharply in the first month for every cohort** — roughly
  50% of the cohort remains active by month 1, then the curve largely
  plateaus into noisy month-to-month swings. Given cohort sizes of 15-60
  customers, those later swings are mostly sample-size noise, not a real
  behavioral trend.
- **Maharashtra leads revenue by state by a wide margin**, consistent with it
  representing the largest share of the customer base in the dataset.

## Tech Stack

- **Database:** MySQL 8
- **BI Tool:** Power BI Desktop (Power Query, DAX, custom theme JSON)
- **Data:** synthetically generated to simulate an 18-month Indian
  e-commerce business

## Repo Contents

| File/Folder | Description |
|---|---|
| `sql/practice_queries.sql` | Full set of SQL analysis queries |
| `sql/cohort_retention_view.sql` | MySQL `VIEW` powering the retention heatmap |
| `data/` | Source CSVs (customers, products, orders and order_items) |
| `powerbi/` | The complete Power BI project which includes the dashboard as well as the DAX measures |

## Data Note

This dataset is synthetically generated, not sourced from a real company —
no scraped or real customer/transaction data is involved. 

---
