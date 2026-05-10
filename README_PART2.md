# SQL FINANCIAL DATA ANALYSIS — PART 2: ADVANCED ANALYTICS

**Author:** Faheed Ibukun Lamid
**Date:** May 2026
**Dialect:** SQLite (compatible with PostgreSQL; MySQL needs minor syntax changes)

---

## PROJECT OVERVIEW — PART 2

Part 1 (Q1–Q15) analysed a 20-row sample dataset focused on customer churn.

Part 2 (Q16–Q23) extends the analysis with a **realistic multi-table banking schema** and **8 advanced queries** demonstrating production-level SQL techniques:

- **Window functions** — ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, NTILE, SUM OVER
- **Common Table Expressions (CTEs)** — chained WITH statements
- **Multi-table JOINs** — across the full 4-table schema
- **Fraud detection patterns** — AML structuring detection aligned with JMLSG and POCA 2002
- **Cohort retention analysis** — banking growth metric

---

## DATABASE SCHEMA

| Table | Rows | Description |
|-------|------|-------------|
| `branches` | 50 | UK branch locations across 13 regions |
| `customers` | 1,000 | Retail banking customers |
| `accounts` | 1,486 | Current, Savings, ISA, Credit Card, Loan |
| `transactions` | 50,000 | 12 months of transaction-level data |

Schema diagram:

```
branches (50)
    │ branch_id (PK)
    │
    └── customers (1,000)
            │ customer_id (PK)
            │ branch_id (FK)
            │
            └── accounts (1,486)
                    │ account_id (PK)
                    │ customer_id (FK)
                    │
                    └── transactions (50,000)
                            │ transaction_id (PK)
                            │ account_id (FK)
```

---

## HOW TO RUN

```bash
# Build the database (SQLite)
sqlite3 banking.db < 01_schema.sql
sqlite3 banking.db < 02_seed_data.sql

# Run any query
sqlite3 banking.db < 03_advanced_queries.sql
```

The seed data is generated with a fixed random seed (42) so results are reproducible.

---

## QUERY 16 — Top 3 Highest-Spending Customers per Region

**Business question:** Which customers spend the most in each UK region? The bank wants regional VIPs for relationship banking.

**Technique:** `ROW_NUMBER() OVER (PARTITION BY region ORDER BY total_spend DESC)` to rank customers within each region.

**Sample output:**

| region | rank_in_region | customer_name | total_spend |
|--------|---------------|--------------|-------------|
| East Midlands | 1 | Michelle Martin | 139,214.77 |
| East Midlands | 2 | Helen Green | 133,563.14 |
| East Midlands | 3 | Linda Johnson | 111,806.38 |
| North East | 1 | Michael Martin | 131,120.38 |
| North West | 1 | Ronald Harris | 135,972.79 |

**Insight:** East Midlands and North East have the highest regional spenders. Top 3 per region produces 39 VIPs across 13 regions for the relationship banking team.

---

## QUERY 17 — Month-over-Month Transaction Decline (Churn Early-Warning)

**Business question:** Which accounts show a sharp drop in monthly spending? A 50%+ decline can signal disengagement, fraud, or a life event — worth a retention call.

**Technique:** `LAG()` over partitioned account IDs to compute previous-month volume, then percent change in a chained CTE.

**Sample output:**

| account_id | txn_month | monthly_total | prev_month_total | pct_change |
|-----------|-----------|---------------|------------------|-----------|
| 1100 | 2025-04 | 5.20 | 22,739.34 | -99.98% |
| 29 | 2025-05 | 18.05 | 20,215.24 | -99.91% |
| 113 | 2025-04 | 29.94 | 29,393.31 | -99.90% |

**Insight:** These 20 accounts collapsed their activity by >99% month-over-month — strong churn signal. Retention team should outreach within 7 days.

---

## QUERY 18 — Running Account Balance Over Time

**Business question:** What is each account's cumulative balance trajectory? Treasury and risk teams need this for liquidity monitoring and overdraft prediction.

**Technique:** `SUM(amount) OVER (PARTITION BY account_id ORDER BY date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)` for a running total.

**Sample output (Account #1, Savings):**

| transaction_date | amount | running_balance |
|-----------------|--------|----------------|
| 2025-01-01 | -1,395.39 | -1,395.39 |
| 2025-01-02 | 4,101.85 | 2,706.46 |
| 2025-01-03 | -622.67 | 2,083.79 |
| 2025-01-14 | -301.34 | 1,782.45 |
| 2025-02-03 | -929.10 | 853.35 |

**Insight:** Running balance reveals liquidity stress moments that point-in-time snapshots hide.

---

## QUERY 19 — Branch Performance Ranking

**Business question:** Rank all 50 branches by transaction volume. Used for performance reviews and resource allocation.

**Technique:** `RANK()`, `DENSE_RANK()`, and `NTILE(4)` to compare ranking schemes and bucket branches into quartiles.

**Sample output (Top 5 branches):**

| branch_name | city | total_transactions | total_volume | volume_rank | quartile |
|------------|------|-------------------|--------------|-------------|----------|
| Liverpool Bridge | Liverpool | 1,782 | 2,572,107.38 | 1 | 1 |
| Birmingham Central | Birmingham | 1,449 | 2,018,732.96 | 2 | 1 |
| Newcastle Bridge | Newcastle | 1,404 | 1,940,091.71 | 3 | 1 |
| Newcastle Bridge | Newcastle | 1,358 | 1,885,183.90 | 4 | 1 |
| Cardiff Cross | Cardiff | 1,258 | 1,861,283.00 | 5 | 1 |

**Insight:** Liverpool Bridge is the top-performing branch with £2.57M in volume. Top quartile branches drive disproportionate revenue — Q4 branches are candidates for consolidation review.

---

## QUERY 20 — Suspicious Transaction Detection (AML Structuring)

**Business question:** Identify potential structuring — multiple transactions just below the £10,000 reporting threshold. This is a classic AML red flag under **JMLSG guidance and POCA 2002 s.339**.

**Technique:** CTE filters transactions in the £9,000-£9,999 band, then `HAVING COUNT(*) >= 2` flags accounts with repeat near-threshold activity.

**Sample output:**

| account_id | customer_name | geography | suspicious_txn_count | total_flagged |
|-----------|--------------|-----------|---------------------|---------------|
| 615 | Robert Brown | United Kingdom | 8 | £78,505.90 |
| 231 | Paul Cooper | United Kingdom | 7 | £68,363.24 |
| 696 | Lisa Hall | United Kingdom | 7 | £68,085.82 |
| 377 | Laura Harris | France | 6 | £59,292.83 |
| 521 | Robert Williams | United Kingdom | 6 | £59,164.61 |

**Insight:** Robert Brown has 8 transactions totaling £78,505 in the £9K-£10K band — textbook structuring pattern. This pattern would trigger a SAR (Suspicious Activity Report) filing to the NCA under POCA 2002 s.330.

**This query directly mirrors the logic used in production AML systems at HSBC, Barclays, and fintechs like Monzo and ClearBank.**

---

## QUERY 21 — Monthly Active Customer Trend

**Business question:** How many distinct customers transacted each month, and how is the trend moving? Used for product engagement dashboards.

**Technique:** Chained CTEs — first compute monthly active users, then `LAG()` for month-over-month delta.

**Sample output:**

| txn_month | active_customers | mom_change | direction |
|-----------|-----------------|-----------|-----------|
| 2025-01 | 893 | — | BASELINE |
| 2025-02 | 878 | -15 | DECLINE |
| 2025-03 | 880 | +2 | GROWTH |
| 2025-07 | 892 | +4 | GROWTH |
| 2025-12 | 886 | +5 | GROWTH |

**Insight:** Customer engagement stable across 2025 with mild seasonal dips in Feb and Aug. No structural decline.

---

## QUERY 22 — High-Value Customer 360° View

**Business question:** Give relationship managers a complete profile for each high-value customer (>£50,000 total deposits).

**Technique:** 3-table JOIN with aggregation, using `CASE WHEN` inside SUM to split deposits and debt.

**Sample output:**

| customer_name | age | credit_score | num_accounts | total_deposits | total_debt |
|--------------|-----|--------------|--------------|---------------|-----------|
| Betty Jones | 48 | 462 | 3 | £177,746.99 | £0.00 |
| Anthony Harris | 22 | 441 | 3 | £168,912.59 | £0.00 |
| James Brown | 63 | 467 | 2 | £159,995.84 | £0.00 |
| Linda Watson | 21 | 633 | 2 | £159,084.32 | £0.00 |

**Insight:** Several high-deposit customers have poor credit scores (sub-500). Worth investigating whether these represent unusual wealth deposits requiring source-of-funds verification under JMLSG Chapter 6 EDD.

---

## QUERY 23 — Cohort Retention Analysis

**Business question:** For customers who joined in each year, what percentage remain active today? Core banking growth metric.

**Technique:** Three chained CTEs — extract cohort year → count total/active per cohort → calculate retention percentage with `RANK()` over the result.

**Sample output:**

| cohort_year | total_customers | still_active | retention_pct | rank |
|------------|----------------|--------------|---------------|------|
| 2018 | 114 | 88 | 77.19% | 3 |
| 2019 | 138 | 93 | 67.39% | 8 |
| 2020 | 113 | 84 | 74.34% | 5 |
| 2021 | 123 | 91 | 73.98% | 6 |
| 2022 | 125 | 95 | 76.00% | 4 |
| 2023 | 130 | 101 | 77.69% | 1 |
| 2024 | 134 | 98 | 73.13% | 7 |
| 2025 | 123 | 95 | 77.24% | 2 |

**Insight:** 2019 cohort has the lowest retention at 67.39% — worth investigating what changed in onboarding that year. 2023 and 2025 cohorts performing best at 77%+.

---

## TECHNIQUES DEMONSTRATED

| Technique | Used In | Description |
|----------|---------|-------------|
| `ROW_NUMBER() OVER PARTITION` | Q16 | Rank within groups |
| `LAG() OVER` | Q17, Q21 | Compare to previous row |
| `SUM() OVER` | Q18 | Running totals |
| `RANK()` and `DENSE_RANK()` | Q19, Q23 | Compare ranking schemes |
| `NTILE()` | Q19 | Bucket into quartiles |
| Chained CTEs | All | Multi-step logic |
| 3-table JOIN | Q16, Q19, Q22 | Multi-table analysis |
| `HAVING COUNT(*)` | Q20 | Group-level filtering |
| `CASE WHEN` inside SUM | Q22 | Conditional aggregation |

---

## BUSINESS IMPACT

These queries demonstrate the full analytics capability needed for:

- **Banking analytics teams** — branch performance, customer 360, cohort retention
- **Compliance and AML** — structuring detection, source-of-funds investigation
- **Risk and treasury** — liquidity monitoring, overdraft prediction
- **Product and growth** — monthly active users, churn early-warning

---

## REGULATORY ALIGNMENT (Q20 — AML Query)

The structuring detection query (Q20) implements logic aligned with:

- **JMLSG Part I Chapter 5** — Customer Due Diligence
- **JMLSG Part I Chapter 6** — Enhanced Due Diligence
- **POCA 2002 s.330** — Failure to disclose: regulated sector
- **POCA 2002 s.339** — Form and manner of disclosures
- **FATF Recommendation 20** — Reporting of suspicious transactions

---

## FILES IN THIS REPO

| File | Purpose |
|------|---------|
| `01_schema.sql` | Creates the 4-table database schema |
| `02_seed_data.sql` | Inserts 52,536 rows of realistic seed data |
| `03_advanced_queries.sql` | The 8 advanced queries (Q16-Q23) |
| `README.md` | Part 1 (Q1-Q15) documentation |
| `README_PART2.md` | This file — Part 2 documentation |
| `generate_seed.py` | Python script that produced the seed data (reproducible) |

---

**Author:** Faheed Ibukun Lamid
**Date:** May 2026
**Tools:** SQLite 3.45 | Python 3 for data generation
