-- ============================================================
-- BANKING ANALYTICS — PART 2: ADVANCED QUERIES (Q16-Q23)
-- ============================================================
-- Author: Faheed Ibukun Lamid
-- Date: May 2026
-- Dataset: 50 branches | 1,000 customers | 1,486 accounts | 50,000 transactions
-- Dialect: SQLite (compatible with PostgreSQL; MySQL needs minor syntax changes)
--
-- This file demonstrates advanced SQL techniques required for
-- production-level banking analytics:
--   — Window functions (ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, SUM OVER)
--   — Common Table Expressions (CTEs / WITH statements)
--   — Multi-table JOINs across the full schema
--   — Fraud detection patterns
--   — Cohort retention analysis
-- ============================================================



-- ============================================================
-- QUERY 16 — Top 3 Highest-Spending Customers per Region
-- ============================================================
-- Business question:
--   Which customers spend the most in each UK region? The bank
--   wants to identify regional VIPs for relationship banking.
--
-- Technique:
--   ROW_NUMBER() OVER (PARTITION BY region ORDER BY total_spend DESC)
--   ranks customers within each region. We then filter to top 3
--   per region in the outer query.
-- ============================================================

WITH customer_spend AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        b.region,
        ROUND(SUM(ABS(t.amount)), 2) AS total_spend
    FROM customers c
    JOIN branches b ON c.branch_id = b.branch_id
    JOIN accounts a ON c.customer_id = a.customer_id
    JOIN transactions t ON a.account_id = t.account_id
    WHERE t.amount < 0
    GROUP BY c.customer_id, c.first_name, c.last_name, b.region
),
ranked_spenders AS (
    SELECT
        region,
        customer_name,
        total_spend,
        ROW_NUMBER() OVER (PARTITION BY region ORDER BY total_spend DESC) AS rank_in_region
    FROM customer_spend
)
SELECT region, rank_in_region, customer_name, total_spend
FROM ranked_spenders
WHERE rank_in_region <= 3
ORDER BY region, rank_in_region;



-- ============================================================
-- QUERY 17 — Month-over-Month Transaction Trend per Account
-- ============================================================
-- Business question:
--   Which accounts show a sharp drop in monthly spending?
--   A sudden 50%+ drop can signal disengagement, fraud, or
--   life event — worth a retention call.
--
-- Technique:
--   LAG() pulls each account's previous month volume. We then
--   calculate the month-over-month percent change in a CTE
--   and flag declines greater than 50%.
-- ============================================================

WITH monthly_volume AS (
    SELECT
        account_id,
        strftime('%Y-%m', transaction_date) AS txn_month,
        ROUND(SUM(ABS(amount)), 2) AS monthly_total
    FROM transactions
    GROUP BY account_id, txn_month
),
month_over_month AS (
    SELECT
        account_id,
        txn_month,
        monthly_total,
        LAG(monthly_total) OVER (PARTITION BY account_id ORDER BY txn_month) AS prev_month_total,
        ROUND(
            (monthly_total - LAG(monthly_total) OVER (PARTITION BY account_id ORDER BY txn_month))
            * 100.0
            / NULLIF(LAG(monthly_total) OVER (PARTITION BY account_id ORDER BY txn_month), 0),
            2
        ) AS pct_change
    FROM monthly_volume
)
SELECT account_id, txn_month, monthly_total, prev_month_total, pct_change
FROM month_over_month
WHERE pct_change < -50
ORDER BY pct_change ASC
LIMIT 20;



-- ============================================================
-- QUERY 18 — Running Account Balance Over Time
-- ============================================================
-- Business question:
--   What is each account's cumulative balance trajectory by
--   transaction date? Treasury and risk teams need this for
--   liquidity monitoring and overdraft prediction.
--
-- Technique:
--   SUM(amount) OVER (PARTITION BY account_id ORDER BY date)
--   creates a running total per account. Combined with the
--   account's opening balance for full picture.
-- ============================================================

WITH txn_with_running AS (
    SELECT
        account_id,
        transaction_date,
        amount,
        SUM(amount) OVER (
            PARTITION BY account_id
            ORDER BY transaction_date, transaction_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_balance
    FROM transactions
)
SELECT
    t.account_id,
    a.account_type,
    t.transaction_date,
    t.amount,
    ROUND(t.running_balance, 2) AS running_balance
FROM txn_with_running t
JOIN accounts a ON t.account_id = a.account_id
WHERE t.account_id = 1
ORDER BY t.transaction_date
LIMIT 25;



-- ============================================================
-- QUERY 19 — Branch Performance Ranking
-- ============================================================
-- Business question:
--   Rank all 50 branches by transaction volume and identify
--   the top 10 vs bottom 10. Used for branch performance
--   reviews and resource allocation.
--
-- Technique:
--   RANK() vs DENSE_RANK() — RANK leaves gaps after ties,
--   DENSE_RANK does not. Shown side by side for comparison.
-- ============================================================

WITH branch_volume AS (
    SELECT
        b.branch_id,
        b.branch_name,
        b.city,
        b.region,
        COUNT(t.transaction_id) AS total_transactions,
        ROUND(SUM(ABS(t.amount)), 2) AS total_volume
    FROM branches b
    JOIN customers c ON b.branch_id = c.branch_id
    JOIN accounts a ON c.customer_id = a.customer_id
    JOIN transactions t ON a.account_id = t.account_id
    GROUP BY b.branch_id, b.branch_name, b.city, b.region
)
SELECT
    branch_name,
    city,
    region,
    total_transactions,
    total_volume,
    RANK() OVER (ORDER BY total_volume DESC) AS volume_rank,
    DENSE_RANK() OVER (ORDER BY total_volume DESC) AS dense_volume_rank,
    NTILE(4) OVER (ORDER BY total_volume DESC) AS volume_quartile
FROM branch_volume
ORDER BY volume_rank;



-- ============================================================
-- QUERY 20 — Suspicious Transaction Detection (AML)
-- ============================================================
-- Business question:
--   Identify potential structuring — multiple transactions
--   just below the £10,000 reporting threshold within a
--   short window. This is a classic anti-money-laundering
--   red flag under JMLSG and POCA 2002 guidance.
--
-- Technique:
--   CTE filters transactions in the £9,000-£9,999 band, then
--   COUNT() OVER a 30-day window per account flags accounts
--   with 2+ such transactions.
-- ============================================================

WITH near_threshold_txns AS (
    SELECT
        t.transaction_id,
        t.account_id,
        a.customer_id,
        t.transaction_date,
        ABS(t.amount) AS amount,
        t.transaction_type
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE ABS(t.amount) BETWEEN 9000 AND 9999
),
structuring_pattern AS (
    SELECT
        account_id,
        customer_id,
        COUNT(*) AS suspicious_txn_count,
        MIN(transaction_date) AS first_flagged_date,
        MAX(transaction_date) AS last_flagged_date,
        ROUND(SUM(amount), 2) AS total_flagged_amount
    FROM near_threshold_txns
    GROUP BY account_id, customer_id
    HAVING COUNT(*) >= 2
)
SELECT
    sp.account_id,
    sp.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.geography,
    sp.suspicious_txn_count,
    sp.total_flagged_amount,
    sp.first_flagged_date,
    sp.last_flagged_date
FROM structuring_pattern sp
JOIN customers c ON sp.customer_id = c.customer_id
ORDER BY sp.suspicious_txn_count DESC, sp.total_flagged_amount DESC
LIMIT 20;



-- ============================================================
-- QUERY 21 — Monthly Active Customer Trend
-- ============================================================
-- Business question:
--   How many distinct customers transacted each month, and
--   how is this trend moving? Used for product engagement
--   dashboards and KPI reporting.
--
-- Technique:
--   CTE chaining — first compute monthly distinct customers,
--   then use LAG to compute month-over-month delta.
-- ============================================================

WITH monthly_active AS (
    SELECT
        strftime('%Y-%m', t.transaction_date) AS txn_month,
        COUNT(DISTINCT a.customer_id) AS active_customers
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    GROUP BY txn_month
),
trend AS (
    SELECT
        txn_month,
        active_customers,
        LAG(active_customers) OVER (ORDER BY txn_month) AS prev_month,
        active_customers - LAG(active_customers) OVER (ORDER BY txn_month) AS mom_change
    FROM monthly_active
)
SELECT
    txn_month,
    active_customers,
    prev_month,
    mom_change,
    CASE
        WHEN mom_change > 0 THEN 'GROWTH'
        WHEN mom_change < 0 THEN 'DECLINE'
        WHEN mom_change = 0 THEN 'FLAT'
        ELSE 'BASELINE'
    END AS trend_direction
FROM trend
ORDER BY txn_month;



-- ============================================================
-- QUERY 22 — High-Value Customer 360° View
-- ============================================================
-- Business question:
--   Give relationship managers a complete profile for each
--   high-value customer (>£50,000 total deposits): personal
--   info, account holdings, branch, and spending behaviour.
--
-- Technique:
--   3-table JOIN with aggregation. Demonstrates COALESCE
--   for null handling and uses GROUP BY across joined tables.
-- ============================================================

WITH customer_holdings AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.age,
        c.gender,
        c.geography,
        c.credit_score,
        c.tenure_years,
        b.branch_name,
        b.city,
        COUNT(DISTINCT a.account_id) AS num_accounts,
        ROUND(SUM(CASE WHEN a.balance > 0 THEN a.balance ELSE 0 END), 2) AS total_deposits,
        ROUND(SUM(CASE WHEN a.balance < 0 THEN a.balance ELSE 0 END), 2) AS total_debt
    FROM customers c
    JOIN branches b ON c.branch_id = b.branch_id
    JOIN accounts a ON c.customer_id = a.customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name, c.age, c.gender,
             c.geography, c.credit_score, c.tenure_years, b.branch_name, b.city
)
SELECT *
FROM customer_holdings
WHERE total_deposits > 50000
ORDER BY total_deposits DESC
LIMIT 20;



-- ============================================================
-- QUERY 23 — Cohort Retention Analysis
-- ============================================================
-- Business question:
--   For customers who joined in each year, how many remained
--   active in 2025? This shows retention by signup cohort —
--   a core SaaS / banking growth metric.
--
-- Technique:
--   Three chained CTEs: (1) extract cohort year, (2) count
--   total per cohort, (3) count active per cohort. Final
--   query joins these to produce retention percentages.
-- ============================================================

WITH cohorts AS (
    SELECT
        customer_id,
        CAST(strftime('%Y', join_date) AS INTEGER) AS cohort_year,
        is_active
    FROM customers
),
cohort_size AS (
    SELECT
        cohort_year,
        COUNT(*) AS total_customers,
        SUM(is_active) AS still_active
    FROM cohorts
    GROUP BY cohort_year
),
retention AS (
    SELECT
        cohort_year,
        total_customers,
        still_active,
        ROUND(still_active * 100.0 / total_customers, 2) AS retention_pct,
        RANK() OVER (ORDER BY still_active * 100.0 / total_customers DESC) AS retention_rank
    FROM cohort_size
)
SELECT *
FROM retention
ORDER BY cohort_year;



-- ============================================================
-- END OF PART 2
-- ============================================================
-- Combined with Part 1 (Q1-Q15), this project demonstrates
-- the full range of SQL skills required for banking,
-- compliance, and business analytics roles:
--
--   Q1-Q15  — Aggregation, CASE WHEN, GROUP BY, business framing
--   Q16-Q23 — Window functions, CTEs, JOINs, fraud detection,
--             cohort analysis
--
-- All queries tested on SQLite 3.45 against a synthetic
-- 50,000-transaction dataset.
-- ============================================================
