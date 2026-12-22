/*
- Project: Minor Project 3 - RedFlag (SQL Fraud / Anomaly Analysis)
- Program: Unlox Academy - Data Science & Data Analytics (Oct 2026 Cohort)
- Name: Supriya S
- Roll No: EC26B1048
- Database: redflag (Table: transactions, 200,594 rows)
 */

USE redflag;

-- ============================================================
-- TIER 1: FOUNDATIONAL FRAUD PATTERNS (P1 - P5)
-- ============================================================
-- PATTERN 1: VELOCITY FRAUD
-- What I'm looking for: Users with 30 or more distinct transactions on a single calendar date (bot/churning/ATO signature).
-- Expected suspects: ~45-55 user-days.
-- ============================================================
SELECT
    user_id,
    DATE(txn_time) AS attack_date,
    COUNT(*) AS daily_txn_count
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY daily_txn_count DESC;
-- Findings: [P1 count] user-days flagged (expected ~45-55). Top: user 14501 (2024-03-10, 62).

-- ============================================================
-- PATTERN 2: ROUND-AMOUNT CLUSTERING
-- What I'm looking for: Users with 15+ transactions matching exact round amounts (100, 200, 500, 1000, 2000, 5000, 10000).
-- Expected suspects: Exactly 25.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS round_txn_count,
    SUM(amount) AS round_total_amount
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_txn_count DESC;
-- Findings: [P2 count] users flagged (expected 25). Top: user 14533 (30 txns, 53800.00), user 14534 (30 txns, 80800.00)

-- ============================================================
-- PATTERN 3: CARD TESTING
-- What I'm looking for: Users with 30+ transactions under 10 in a single day to probe active card numbers.
-- Expected suspects: Exactly 20.
-- ============================================================
SELECT
    user_id,
    DATE(txn_time) AS test_date,
    COUNT(*) AS micro_txn_count
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY micro_txn_count DESC;
-- Findings: 20 suspect user-days flagged (matches 20). Top: user 14564 (59 on 2024-02-15), user 14566 (59 on 2024-03-15).

-- ============================================================
-- PATTERN 4: FAILED-THEN-SUCCEEDED (Simplified Week 3)
-- What I'm looking for: Users with 20 or more FAILED transactions (scripted card-testing/retry signature).
-- Expected suspects: Exactly 25.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS failed_txn_count
FROM transactions
WHERE status = 'FAILED'
GROUP BY user_id
HAVING COUNT(*) >= 20
ORDER BY failed_txn_count DESC;
-- Findings: 25 users flagged (matches 25). Top: user 14595 (35 failed), user 14593 (34 failed)

-- ============================================================
-- PATTERN 5: ODD-HOUR CONCENTRATION
-- What I'm looking for: Users with at least 30 total transactions where 80%+ happen during hours 2, 3, or 4 (2 AM - 5 AM).
-- Expected suspects: Exactly 20.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) AS odd_hour_txns,
    ROUND(
        SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) / COUNT(*),
        4
    ) AS odd_hour_ratio
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
   AND (SUM(CASE WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1 ELSE 0 END) / COUNT(*)) >= 0.80
ORDER BY odd_hour_ratio DESC, total_txns DESC;
-- Findings: 20 users flagged (matches 20). Top: user 14606 (0.9423, 52 txns), user 14609 (0.9375, 48 txns).

-- ============================================================
-- TIER 2: INTERMEDIATE FRAUD PATTERNS (P6 - P10)
-- ============================================================
-- PATTERN 6: MULE ACCOUNTS (Simplified Week 3)
-- What I'm looking for: Users with 8 or more CREDIT transactions (potential pass-through/mule account activity).
-- Expected suspects: Exactly 30.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS credit_txn_count,
    SUM(amount) AS total_credit_amount
FROM transactions
WHERE txn_type = 'CREDIT'
GROUP BY user_id
HAVING COUNT(*) >= 8
ORDER BY credit_txn_count DESC;
-- Findings: 30 users flagged (matches 30). Top: user 14630 (15 credits, 879367.37), user 14637 (15 credits, 874166.19).

-- ============================================================
-- PATTERN 7: REFUND ABUSE
-- What I'm looking for: Users with 20+ total transactions where refunds account for more than 40% of activity.
-- Expected suspects: 24-25.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS total_txns,
    SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) AS refund_txns,
    ROUND(
        SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) / COUNT(*),
        4
    ) AS refund_ratio
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20
   AND (SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) / COUNT(*)) > 0.40
ORDER BY refund_ratio DESC, total_txns DESC;
-- Findings: 24 users flagged (within 24-25). Top: user 14662 (0.6410, 39 txns), user 14670 (0.6400, 50 txns).

-- ============================================================
-- PATTERN 8: MERCHANT COLLUSION
-- What I'm looking for: Merchants where the top 5 users by spend account for more than 60% of total merchant volume.
-- Expected suspects: Exactly 15 merchants.
-- ============================================================
WITH merchant_user_spend AS (
    SELECT
        merchant_id,
        user_id,
        SUM(amount) AS user_spend,
        ROW_NUMBER() OVER (
            PARTITION BY merchant_id
            ORDER BY SUM(amount) DESC
        ) AS user_rank
    FROM transactions
    GROUP BY merchant_id, user_id
),
merchant_totals AS (
    SELECT
        merchant_id,
        SUM(user_spend) AS total_merchant_volume,
        SUM(CASE WHEN user_rank <= 5 THEN user_spend ELSE 0 END) AS top5_user_volume
    FROM merchant_user_spend
    GROUP BY merchant_id
)
SELECT
    merchant_id,
    top5_user_volume,
    total_merchant_volume,
    ROUND(top5_user_volume / total_merchant_volume, 4) AS top5_share
FROM merchant_totals
WHERE total_merchant_volume > 0
  AND (top5_user_volume / total_merchant_volume) > 0.60
ORDER BY top5_share DESC;
-- Findings: 15 merchants flagged (matches 15). Top: merchant 12 (0.9991 share), merchant 8 (0.9987 share).

-- ============================================================
-- PATTERN 9: JUST-UNDER-THRESHOLD (STRUCTURING)
-- What I'm looking for: Users with 10 or more transactions at exactly 9999.00 to evade KYC checks.
-- Expected suspects: Exactly 20.
-- ============================================================
SELECT
    user_id,
    COUNT(*) AS structuring_txn_count,
    SUM(amount) AS total_structured_amount
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY structuring_txn_count DESC;
-- Findings: 20 users flagged (matches 20). Top: user 14680 (25 txns, 249975.00), user 14690 (25 txns, 249975.00).

-- ============================================================
-- PATTERN 10: DORMANT-THEN-ACTIVE
-- What I'm looking for: Users with a 90+ day gap between consecutive transactions followed by 15+ post-gap transactions.
-- Expected suspects: 25-27.
-- ============================================================
WITH ordered_txns AS (
    SELECT
        user_id,
        txn_time,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS prev_txn_time
    FROM transactions
),
dormancy_gaps AS (
    SELECT
        user_id,
        txn_time AS reactivation_time,
        TIMESTAMPDIFF(DAY, prev_txn_time, txn_time) AS gap_days
    FROM ordered_txns
    WHERE prev_txn_time IS NOT NULL
      AND TIMESTAMPDIFF(DAY, prev_txn_time, txn_time) >= 90
),
post_gap_activity AS (
    SELECT
        d.user_id,
        MIN(d.gap_days) AS max_gap_days,
        COUNT(t.txn_id) AS post_gap_txns
    FROM dormancy_gaps d
    JOIN transactions t
      ON t.user_id = d.user_id
     AND t.txn_time >= d.reactivation_time
    GROUP BY d.user_id
)
SELECT
    user_id,
    max_gap_days,
    post_gap_txns
FROM post_gap_activity
HAVING post_gap_txns >= 15
ORDER BY post_gap_txns DESC, max_gap_days DESC;
-- Findings: 26 users flagged (within 25-27). Top: user 14526 (102-day gap, 55 txns), user 14708 (165-day gap, 28 txns).

-- ============================================================
-- TIER 3: ADVANCED WINDOW-FUNCTION PATTERNS (P11 - P12)
-- ============================================================
-- PATTERN 11: VELOCITY SPIKE
-- What I'm looking for: Users whose peak monthly txn count is >= 5x their average monthly count (peak >= 20).
-- Expected suspects: 35-45.
-- ============================================================
WITH monthly_counts AS (
    SELECT
        user_id,
        DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
        COUNT(*) AS monthly_txns
    FROM transactions
    GROUP BY user_id, DATE_FORMAT(txn_time, '%Y-%m')
),
user_stats AS (
    SELECT
        user_id,
        MAX(monthly_txns) AS peak_monthly_txns,
        AVG(monthly_txns) AS avg_monthly_txns
    FROM monthly_counts
    GROUP BY user_id
)
SELECT
    user_id,
    peak_monthly_txns,
    ROUND(avg_monthly_txns, 2) AS avg_monthly_txns,
    ROUND(peak_monthly_txns / avg_monthly_txns, 2) AS spike_ratio
FROM user_stats
WHERE peak_monthly_txns >= 20
  AND avg_monthly_txns > 0
  AND (peak_monthly_txns / avg_monthly_txns) >= 5
ORDER BY spike_ratio DESC, peak_monthly_txns DESC;
-- Findings: 3 users flagged (below expected 35-45; diagnostic also returned 3). Top: user 14517 (5.13x, peak 41), user 14504 (5.09x, peak 45).

-- ============================================================
-- PATTERN 12: GEOGRAPHIC IMPOSSIBILITY
-- What I'm looking for: Users with consecutive transactions in different cities within 60 minutes.
-- Expected suspects: Exactly 15.
-- ============================================================
WITH geo_seq AS (
    SELECT
        user_id,
        city,
        txn_time,
        LAG(city) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS prev_city,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS prev_txn_time
    FROM transactions
)
SELECT
    user_id,
    COUNT(*) AS impossible_jumps,
    MIN(TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time)) AS min_gap_minutes
FROM geo_seq
WHERE prev_city IS NOT NULL
  AND city <> prev_city
  AND TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time) <= 60
GROUP BY user_id
ORDER BY impossible_jumps DESC, min_gap_minutes ASC;
-- Findings: 15 users flagged (matches 15). Top: user 14755 (8 jumps, 26-min gap), user 14743 (7 jumps, 16-min gap).