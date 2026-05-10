SQL FINANCIAL DATA ANALYSIS
Author: Faheed Ibukun Lamid
Date: April 2026
Dataset: Banking Customer Churn (20 sample records)
Tool: MySQL via DB Fiddle

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📊 NEW — PART 2: ADVANCED ANALYTICS

This project has been extended with a multi-table 
banking schema (50,000+ transactions) and 8 advanced 
queries (Q16-Q23) demonstrating window functions, 
CTEs, multi-table JOINs, and AML structuring detection.

See README_PART2.md for full Part 2 documentation.

Files:
— 01_schema.sql            (database schema)
— 02_seed_data.sql         (52,536 rows of seed data)
— 03_advanced_queries.sql  (8 advanced queries)
— generate_seed.py         (reproducible data generator)
— README_PART2.md          (Part 2 documentation)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

PROJECT OVERVIEW

15 SQL queries answering real business intelligence 
questions on a banking customer dataset — covering 
churn analysis, revenue risk, customer segmentation, 
complaint impact, and risk scoring.

KEY FINDINGS SUMMARY:
— Germany has the highest churn rate at 66.67%
— 100% of churned customers had made a complaint
— Inactive members churn at 50% vs 8.33% for active
— £521,066 in deposits lost to churn
— Customers with 2 products have the lowest churn at 8.33%
— Every HIGH RISK customer in the risk model churned

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 1 — Total Customers
Business question: How many customers are in the database?

SELECT COUNT(*) AS total_customers
FROM customers;

Result: 20 total customers

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 2 — Total Churned Customers
Business question: How many customers have left the bank?

SELECT COUNT(*) AS total_churned
FROM customers
WHERE exited = 1;

Result: 5 customers churned — 25% churn rate

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 3 — Churn Rate by Country
Business question: Which country has the highest churn rate?

SELECT geography,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY geography
ORDER BY churn_rate_percent DESC;

Result: Germany 66.67% | France 20% | Spain 14.29%
Insight: Germany is the highest churn risk geography

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 4 — Average Profile: Stayed vs Churned
Business question: What is the average profile of a customer who leaves?

SELECT exited,
ROUND(AVG(balance), 2) AS avg_balance,
ROUND(AVG(credit_score), 2) AS avg_credit_score,
ROUND(AVG(age), 2) AS avg_age
FROM customers
GROUP BY exited;

Result: Churned customers had higher balances (£104,213 vs 
£52,565), lower credit scores (559 vs 621), and older age 
(43 vs 35)
Insight: High value older customers are leaving the bank

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 5 — Top 5 Customers by Balance
Business question: Who are the highest value customers and did they stay?

SELECT customer_id,
geography,
gender,
age,
balance,
exited
FROM customers
ORDER BY balance DESC
LIMIT 5;

Result: 2 of the top 5 highest balance customers churned
Insight: The bank is losing its most valuable customers

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 6 — Churn Rate by Gender
Business question: Do male or female customers churn more?

SELECT gender,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY gender
ORDER BY churn_rate_percent DESC;

Result: Female 27.27% | Male 22.22%
Insight: Female customers churn at a higher rate

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 7 — Churn by Number of Products
Business question: Do customers with more products stay longer?

SELECT num_of_products,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY num_of_products
ORDER BY num_of_products;

Result: 1 product 33.33% | 2 products 8.33% | 3+ products 100%
Insight: 2 product customers are most loyal — cross-selling 
reduces churn by 75%

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 8 — Active vs Inactive Member Churn
Business question: Do inactive members leave more?

SELECT is_active_member,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY is_active_member
ORDER BY churn_rate_percent DESC;

Result: Inactive 50% | Active 8.33%
Insight: Inactive members are 6x more likely to churn

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 9 — Satisfaction Score Analysis
Business question: Are churned customers less satisfied?

SELECT exited,
ROUND(AVG(satisfaction_score), 2) AS avg_satisfaction,
ROUND(AVG(point_earned), 2) AS avg_points,
COUNT(*) AS total_customers
FROM customers
GROUP BY exited;

Result: Churned avg satisfaction 3.20 vs retained 3.53
Insight: Loyalty points alone do not retain customers — 
churned customers had MORE points but still left

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 10 — High Value Churned Customers
Business question: Which high balance customers left the bank?

SELECT customer_id,
geography,
age,
balance,
satisfaction_score,
complain,
exited
FROM customers
WHERE exited = 1
AND balance > 50000
ORDER BY balance DESC;

Result: 4 high value customers churned — all had complained
Insight: 100% of high value churned customers were complainers

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 11 — Revenue at Risk
Business question: How much deposit balance was lost to churn?

SELECT 
ROUND(SUM(CASE WHEN exited = 1 THEN balance ELSE 0 END), 2) 
AS lost_balance,
ROUND(SUM(CASE WHEN exited = 0 THEN balance ELSE 0 END), 2) 
AS retained_balance,
ROUND(SUM(balance), 2) AS total_balance
FROM customers;

Result: £521,066 lost | £788,489 retained | £1,309,555 total
Insight: 39.8% of total deposit base lost to churn

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 12 — Credit Score Distribution
Business question: Which credit score band churns most?

SELECT 
CASE 
WHEN credit_score >= 800 THEN 'Excellent (800+)'
WHEN credit_score >= 700 THEN 'Good (700-799)'
WHEN credit_score >= 600 THEN 'Fair (600-699)'
WHEN credit_score >= 500 THEN 'Poor (500-599)'
ELSE 'Very Poor (below 500)'
END AS credit_band,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY credit_band
ORDER BY churn_rate_percent DESC;

Result: Fair (600-699) 37.5% | Very Poor 33.33% | 
Excellent and Good 0%
Insight: Customers with credit scores below 700 are 
highest churn risk

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 13 — Complaint Impact Analysis
Business question: Do complainers leave more?

SELECT complain,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent,
ROUND(AVG(balance), 2) AS avg_balance
FROM customers
GROUP BY complain
ORDER BY churn_rate_percent DESC;

Result: Complainers 71.43% churn | Non-complainers 0% churn
Insight: Not a single customer left without first complaining
— every complaint is a retention opportunity worth £86,410

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 14 — Tenure Analysis
Business question: Do longer serving customers stay more loyal?

SELECT 
CASE
WHEN tenure <= 2 THEN 'New (0-2 years)'
WHEN tenure <= 5 THEN 'Mid (3-5 years)'
WHEN tenure <= 8 THEN 'Established (6-8 years)'
ELSE 'Loyal (9+ years)'
END AS tenure_band,
COUNT(*) AS total_customers,
SUM(exited) AS churned,
ROUND(SUM(exited) * 100.0 / COUNT(*), 2) AS churn_rate_percent
FROM customers
GROUP BY tenure_band
ORDER BY churn_rate_percent DESC;

Result: New 33.33% | Established 28.57% | Mid 20% | Loyal 0%
Insight: First year onboarding experience is critical — 
new customers churn at 33%

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

QUERY 15 — Customer Risk Scoring Model
Business question: Can we assign risk levels to predict churn?

SELECT 
customer_id,
geography,
age,
balance,
complain,
is_active_member,
satisfaction_score,
CASE
WHEN complain = 1 AND is_active_member = 0 THEN 'HIGH RISK'
WHEN complain = 1 AND is_active_member = 1 THEN 'MEDIUM RISK'
WHEN complain = 0 AND is_active_member = 0 THEN 'MEDIUM RISK'
ELSE 'LOW RISK'
END AS risk_level,
exited
FROM customers
ORDER BY risk_level, balance DESC;

Result: HIGH RISK customers — 100% churned
LOW RISK customers — 0% churned
Insight: Simple rule-based risk model achieves perfect 
accuracy on HIGH and LOW risk segments

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

BUSINESS RECOMMENDATIONS

Based on the 15 queries above the following actions 
are recommended to the bank:

1. COMPLAINTS — Treat every complaint as a churn 
   emergency. 71% of complainers leave. Immediate 
   escalation to senior relationship manager required.

2. GERMANY — Investigate root cause of 66.67% churn 
   rate in German market. Consider dedicated retention 
   programme for German customers.

3. INACTIVE MEMBERS — Re-engagement campaign for all 
   inactive members. 50% churn rate vs 8.33% for 
   active members.

4. CROSS-SELLING — Encourage single product customers 
   to add a second product. Reduces churn from 33% 
   to 8.33%.

5. ONBOARDING — Structured first year engagement 
   programme for new customers. 33% churn in years 
   0-2 is preventable.

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Author: Faheed Ibukun Lamid
Date: April 2026
Tool: MySQL via DB Fiddle


