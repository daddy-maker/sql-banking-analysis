-- ============================================================
-- BANKING ANALYTICS — DATABASE SCHEMA
-- ============================================================
-- Author: Faheed Ibukun Lamid
-- Date: May 2026
-- Dialect: SQLite (compatible with MySQL/PostgreSQL with minor changes)
--
-- This schema models a realistic retail banking dataset with
-- 4 normalised tables and foreign key relationships:
--
--   branches       — 50 branch locations across UK regions
--   customers      — 1,000 retail banking customers
--   accounts       — 1,500 accounts (some customers have multiple)
--   transactions   — 50,000 transaction records over 12 months
--
-- Designed for analytics queries demonstrating:
--   — CTEs (WITH statements)
--   — Window functions (ROW_NUMBER, RANK, LAG, LEAD, SUM OVER)
--   — Multi-table JOINs
--   — Fraud detection patterns
--   — Cohort analysis
-- ============================================================

DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS accounts;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS branches;

-- ============================================================
-- BRANCHES TABLE
-- ============================================================
CREATE TABLE branches (
    branch_id       INTEGER PRIMARY KEY,
    branch_name     TEXT NOT NULL,
    city            TEXT NOT NULL,
    region          TEXT NOT NULL,
    opening_year    INTEGER NOT NULL
);

-- ============================================================
-- CUSTOMERS TABLE
-- ============================================================
CREATE TABLE customers (
    customer_id     INTEGER PRIMARY KEY,
    first_name      TEXT NOT NULL,
    last_name       TEXT NOT NULL,
    age             INTEGER NOT NULL,
    gender          TEXT NOT NULL,
    geography       TEXT NOT NULL,
    credit_score    INTEGER NOT NULL,
    tenure_years    INTEGER NOT NULL,
    join_date       DATE NOT NULL,
    branch_id       INTEGER NOT NULL,
    is_active       INTEGER NOT NULL,
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

-- ============================================================
-- ACCOUNTS TABLE
-- ============================================================
CREATE TABLE accounts (
    account_id      INTEGER PRIMARY KEY,
    customer_id     INTEGER NOT NULL,
    account_type    TEXT NOT NULL,
    balance         REAL NOT NULL,
    opened_date     DATE NOT NULL,
    status          TEXT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

-- ============================================================
-- TRANSACTIONS TABLE
-- ============================================================
CREATE TABLE transactions (
    transaction_id      INTEGER PRIMARY KEY,
    account_id          INTEGER NOT NULL,
    transaction_date    DATE NOT NULL,
    transaction_type    TEXT NOT NULL,
    amount              REAL NOT NULL,
    merchant_category   TEXT,
    description         TEXT,
    FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

-- ============================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================
CREATE INDEX idx_transactions_account ON transactions(account_id);
CREATE INDEX idx_transactions_date ON transactions(transaction_date);
CREATE INDEX idx_accounts_customer ON accounts(customer_id);
CREATE INDEX idx_customers_branch ON customers(branch_id);
