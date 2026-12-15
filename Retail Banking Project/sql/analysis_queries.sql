-- SECTION 4 : PROBLEM STATEMENTS  (write ONE final SQL query per question)
-- Difficulty: [Advanced] = joins + CTEs / window functions / subqueries
--             [Expert]   = multi-step logic, gaps-and-islands, cohorts, recursive CTEs
-- Tip: state any assumption as a comment above your query.
-- --------------------------------------------------------------------------

-- Q01 
--     Calculate monthly inflow, outflow and net flow for all accounts, with the month-over-month change and
--     a 3-month moving average of net flow. In which months did net flow turn negative?
-- >>> Write your query below
WITH monthly AS (
    SELECT DATE_FORMAT(txn_date, '%Y-%m') AS month,
        SUM(CASE WHEN txn_type = 'Credit' THEN amount ELSE 0 END) AS inflow,
        SUM(CASE WHEN txn_type = 'Debit' THEN amount ELSE 0 END) AS outflow
    FROM transactions
    GROUP BY month
)
SELECT *,
    inflow - outflow AS net_flow,
    (inflow - outflow) - LAG(inflow - outflow)
        OVER (ORDER BY month) AS mom_change,
    ROUND(AVG(inflow - outflow) OVER (
        ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg,
    CASE WHEN inflow < outflow THEN 'Negative'
         ELSE 'Positive' END AS flow_status
FROM monthly
ORDER BY month;

-- Q02 
--     Compute savings rate per customer = (credits - debits) / credits across all their accounts
--     for 2023 and bucket customers into High (>30%), Medium (10-30%), Low (<10%) savers. Show
--     counts per occupation.
-- >>> Write your query below
WITH savings AS (
    SELECT c.customer_id, c.occupation,
        SUM(IF(t.txn_type='Credit', t.amount, 0)) AS credits,
        SUM(IF(t.txn_type='Debit', t.amount, 0)) AS debits
    FROM customers c
    JOIN accounts a ON c.customer_id = a.customer_id
    JOIN transactions t ON a.account_id = t.account_id
    WHERE YEAR(t.txn_date) = 2023
    GROUP BY c.customer_id, c.occupation
)
SELECT occupation,
    CASE
        WHEN credits = 0 THEN 'No Credits'
        WHEN (credits-debits)/credits > 0.30 THEN 'High'
        WHEN (credits-debits)/credits >= 0.10 THEN 'Medium'
        ELSE 'Low'
    END AS saver_category,
    COUNT(*) AS total_customers
FROM savings
GROUP BY occupation, saver_category;

-- Q03 
--     Rank branches by total balance, number of active accounts and average balance per account;
--     also show each branch's share of the bank's total balance and a rank change versus ranking
--     by number of customers.
-- >>> Write your query below
WITH branch AS (
    SELECT b.branch_name,
        SUM(a.balance) AS total_balance,
        SUM(a.status = 'Active') AS active_accounts,
        AVG(a.balance) AS avg_balance,
        COUNT(DISTINCT a.customer_id) AS total_customers
    FROM branches b
    JOIN accounts a ON b.branch_id = a.branch_id
    GROUP BY b.branch_id, b.branch_name
    )
SELECT *,
    RANK() OVER(ORDER BY total_balance DESC) AS balance_rank,
    RANK() OVER(ORDER BY active_accounts DESC) AS active_rank,
    RANK() OVER(ORDER BY avg_balance DESC) AS avg_rank,
    ROUND(total_balance * 100 / SUM(total_balance) OVER(), 2) AS balance_share,
    CAST(RANK() OVER(ORDER BY total_customers DESC) AS SIGNED) -
    CAST(RANK() OVER(ORDER BY total_balance DESC) AS SIGNED) AS rank_change
FROM branch
ORDER BY balance_rank;

-- Q04 
--     Find the top 3 spending categories for every occupation (by debit amount) using DENSE_RANK,
--     with each category's share of the occupation's total debit spend.
-- >>> Write your query below
WITH cte AS (
    SELECT c.occupation, t.category,
        SUM(t.amount) AS spending,
        DENSE_RANK() OVER(PARTITION BY c.occupation
            ORDER BY SUM(t.amount) DESC) AS rnk,
        ROUND(SUM(t.amount)*100/SUM(SUM(t.amount))
            OVER(PARTITION BY c.occupation),2) AS spend_share
    FROM customers c
    JOIN accounts a ON c.customer_id = a.customer_id
    JOIN transactions t ON a.account_id = t.account_id
    WHERE t.txn_type = 'Debit'
    GROUP BY c.occupation, t.category
)
SELECT * FROM cte 
WHERE rnk <= 3
ORDER BY occupation, rnk;

-- Q05 
--     Loan portfolio quality: for each loan_type show disbursed principal, number of loans,
--     default rate and average interest rate. Which type has the highest default rate among loans
--     with credit score below 650?
-- >>> Write your query below
SELECT l.loan_type,
    SUM(l.principal) AS total_principal,
    COUNT(*) AS total_loans,
    ROUND(AVG(l.loan_status='Defaulted')*100,2) AS default_rate,
    ROUND(AVG(l.interest_rate),2) AS avg_interest,
    ROUND(AVG(CASE WHEN c.credit_score < 650
        THEN l.loan_status='Defaulted' END)*100,2) AS low_score_default_rate
FROM loans l
JOIN customers c ON l.customer_id = c.customer_id
GROUP BY l.loan_type
ORDER BY low_score_default_rate DESC;

-- Q06 
--     Compute PAR (portfolio at risk) = principal of loans with at least one Missed payment /
--     total active+defaulted principal, by loan type and by credit-score band (<600, 600-699,
--     700-799, 800+).
-- >>> Write your query below
SELECT l.loan_type,
    CASE
        WHEN c.credit_score < 600 THEN 'Below 600'
        WHEN c.credit_score < 700 THEN '600-699'
        WHEN c.credit_score < 800 THEN '700-799'
        ELSE '800+'
    END AS credit_band,
    SUM(l.principal) AS total_principal,
    ROUND(100 * SUM(IF(p.loan_id IS NOT NULL, l.principal, 0))
        / SUM(l.principal), 2) AS PAR
FROM loans l
JOIN customers c ON l.customer_id = c.customer_id
LEFT JOIN (
    SELECT DISTINCT loan_id FROM loan_payments
    WHERE payment_status = 'Missed'
) p ON l.loan_id = p.loan_id
WHERE l.loan_status IN ('Active', 'Defaulted')
GROUP BY l.loan_type, credit_band
ORDER BY PAR DESC;

-- Q07 
--     Fraud analysis: share of flagged transactions by channel and by amount band; show the 10
--     accounts with the most flagged transactions and whether they are among the top 10% in
--     transaction volume (PERCENT_RANK).
-- >>> Write your query below

WITH account_volume AS (
    SELECT
        account_id,
        COUNT(*) AS total_transactions,
        SUM(is_flagged = 1) AS flagged_transactions
    FROM transactions
    GROUP BY account_id),
ranked_accounts AS (
    SELECT *,
        PERCENT_RANK() OVER (
            ORDER BY total_transactions
        ) AS volume_rank
    FROM account_volume)
SELECT
    account_id,
    total_transactions,
    flagged_transactions,
    ROUND(volume_rank, 2) AS volume_percent_rank,
    CASE
        WHEN volume_rank >= 0.90 THEN 'Yes'
        ELSE 'No'
    END AS top_10_percent
FROM ranked_accounts
ORDER BY flagged_transactions DESC
LIMIT 10;


-- Q08 
--     Find customers whose total monthly debits exceed 90% of their (annual_income / 12) in 3 or
--     more months in 2023 - customers under financial stress - and show whether they also hold a
--     loan with a Late or Missed payment.
-- >>> Write your query below
WITH monthly_debits AS (
    SELECT c.customer_id, c.customer_name, c.annual_income,
        DATE_FORMAT(t.txn_date,'%Y-%m') AS month,
        SUM(t.amount) AS spending
    FROM customers c
    JOIN accounts a ON c.customer_id=a.customer_id
    JOIN transactions t ON a.account_id=t.account_id
    WHERE t.txn_type='Debit' AND YEAR(t.txn_date)=2023
    GROUP BY c.customer_id, c.customer_name,
        c.annual_income, month
    HAVING SUM(t.amount) > c.annual_income/12*0.90
)
SELECT m.customer_id, m.customer_name,
    COUNT(*) AS stress_months,
    IF(COUNT(DISTINCT p.loan_id)>0,'Yes','No') AS payment_risk
FROM monthly_debits m
LEFT JOIN loans l ON m.customer_id=l.customer_id
LEFT JOIN loan_payments p
    ON l.loan_id=p.loan_id
    AND p.payment_status IN ('Late','Missed')
GROUP BY m.customer_id, m.customer_name
HAVING COUNT(DISTINCT m.month)>=3;

-- Q09 
--     Dormancy risk: accounts that were Active but have had no transaction in the last 90 days of
--     the data (from 2023-10-02). Show the balance at risk by branch and account type.
-- >>> Write your query below
WITH dormant_risk AS (
    SELECT
        a.account_id,
        a.branch_id,
        a.account_type,
        a.balance
    FROM accounts a
    WHERE a.status = 'Active'
        AND NOT EXISTS (
            SELECT 1
            FROM transactions t
            WHERE t.account_id = a.account_id
                AND t.txn_date >= '2023-10-02'
                AND t.txn_date < '2024-01-01')
)
SELECT
    b.branch_name,
    b.city,
    d.account_type,
    COUNT(d.account_id) AS accounts_at_risk,
    ROUND(SUM(d.balance), 2) AS balance_at_risk,
    ROUND(AVG(d.balance), 2) AS avg_balance_at_risk
FROM dormant_risk d
JOIN branches b
    ON d.branch_id = b.branch_id
GROUP BY
    b.branch_id,
    b.branch_name,
    b.city,
    d.account_type
ORDER BY balance_at_risk DESC;

-- Q10 
--     Cross-sell opportunities: customers with a Salary account and annual income above 1,000,000
--     who have no loan and credit score above 750. Rank them within each city by income.
-- >>> Write your query below
WITH eligible_customers AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.city,
        c.occupation,
        c.annual_income,
        c.credit_score
    FROM customers c
    WHERE c.annual_income > 1000000
        AND c.credit_score > 750
        AND EXISTS (
            SELECT customer_id
            FROM accounts a
            WHERE a.customer_id = c.customer_id
                AND a.account_type = 'Salary')
        AND NOT EXISTS (
            SELECT customer_id
            FROM loans l
            WHERE l.customer_id = c.customer_id)
)
SELECT *,
    DENSE_RANK() OVER (
        PARTITION BY city
        ORDER BY annual_income DESC
    ) AS city_income_rank
FROM eligible_customers
ORDER BY city, city_income_rank;

-- Q11 
--     Calculate each loan's outstanding principal estimate by amortising monthly (use the
--     standard EMI formula and the number of months elapsed up to 2023-12-31). Sum outstanding
--     principal by loan type and loan status.
-- >>> Write your query below
-- Assumption: Closed loans have zero outstanding principal.
-- Scheduled payments are assumed to have been made.
WITH loan_emi AS (
    SELECT *,
        LEAST(tenure_months,
            GREATEST(0, TIMESTAMPDIFF(MONTH, start_date, '2023-12-31'))
        ) AS months_elapsed,
        CASE
            WHEN interest_rate = 0
            THEN principal / tenure_months
            ELSE principal * (interest_rate / 1200) *
                 POWER(1 + interest_rate / 1200, tenure_months) /
                 (POWER(1 + interest_rate / 1200, tenure_months) - 1)
        END AS emi
    FROM loans),
outstanding AS (
    SELECT *,
        CASE
            WHEN loan_status = 'Closed' THEN 0
            WHEN interest_rate = 0
                THEN principal - (emi * months_elapsed)
            ELSE
                principal * POWER(1 + interest_rate / 1200, months_elapsed)
                - emi * (POWER(1 + interest_rate / 1200, months_elapsed) - 1)
                  / (interest_rate / 1200)
        END AS remaining_principal
    FROM loan_emi)
SELECT
    loan_type,
    loan_status,
    COUNT(loan_id) AS total_loans,
    ROUND(SUM(principal), 2) AS original_principal,
    ROUND(AVG(emi), 2) AS avg_emi,
    ROUND(SUM(GREATEST(0, remaining_principal)), 2)
        AS outstanding_principal
FROM outstanding
GROUP BY loan_type, loan_status
ORDER BY loan_type, loan_status;

-- Q12 
--     Late-payment pattern: for each customer with at least 3 loan payments, compute the share of
--     payments that were Late or Missed and the average delay in days for Late payments. Segment
--     customers by credit-score band and show the average share per band.
-- >>> Write your query below
WITH customer_payments AS (
    SELECT
        l.customer_id,
        c.credit_score,
        COUNT(*) AS total_payments,
        SUM(CASE WHEN lp.payment_status IN ('Late','Missed')
            THEN 1 ELSE 0 END) AS late_missed,
        AVG(CASE WHEN lp.payment_status = 'Late'
            THEN DATEDIFF(lp.paid_date, lp.due_date) END) AS avg_delay
    FROM loans l
    JOIN customers c ON l.customer_id = c.customer_id
    JOIN loan_payments lp ON l.loan_id = lp.loan_id
    GROUP BY l.customer_id, c.credit_score
    HAVING COUNT(*) >= 3)
SELECT
    CASE
        WHEN credit_score < 600 THEN 'Below 600'
        WHEN credit_score < 700 THEN '600-699'
        WHEN credit_score < 800 THEN '700-799'
        ELSE '800+'
    END AS credit_score_band,
    COUNT(*) AS total_customers,
    ROUND(AVG(late_missed * 100.0 / total_payments), 2) AS avg_late_missed_share,
    ROUND(AVG(avg_delay), 2) AS avg_delay_days
FROM customer_payments
GROUP BY credit_score_band
ORDER BY credit_score_band;

-- Q13 
--     Channel migration: for each year, share of debit transaction amount by channel and the
--     change in UPI share versus the previous year. Break down by age group derived from
--     birth_year.
-- >>> Write your query below
-- Assumption: Age is estimated using transaction year
-- minus birth year, as exact birth dates are unavailable.
WITH channel_data AS (
    SELECT
        YEAR(t.txn_date) AS txn_year,
        CASE
            WHEN YEAR(t.txn_date) - c.birth_year <= 25 THEN '18-25'
            WHEN YEAR(t.txn_date) - c.birth_year <= 35 THEN '26-35'
            WHEN YEAR(t.txn_date) - c.birth_year <= 45 THEN '36-45'
            WHEN YEAR(t.txn_date) - c.birth_year <= 60 THEN '46-60'
            ELSE '60+'
        END AS age_group,
        t.channel,
        SUM(t.amount) AS debit_amount
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN customers c ON a.customer_id = c.customer_id
    WHERE t.txn_type = 'Debit'
    GROUP BY txn_year, age_group, t.channel),
channel_share AS (
    SELECT *,
        ROUND(
            debit_amount * 100.0 /
            SUM(debit_amount) OVER (PARTITION BY txn_year, age_group),
            2) AS channel_share_pct
    FROM channel_data),
upi_trend AS (
    SELECT
        txn_year,
        age_group,
        SUM(CASE WHEN channel = 'UPI'
            THEN channel_share_pct ELSE 0 END) AS upi_share
    FROM channel_share
    GROUP BY txn_year, age_group),
upi_change AS (
    SELECT *,
        upi_share - LAG(upi_share) OVER (
            PARTITION BY age_group ORDER BY txn_year
        ) AS upi_share_change
    FROM upi_trend)
SELECT
    cs.txn_year,
    cs.age_group,
    cs.channel,
    cs.debit_amount,
    cs.channel_share_pct,
    uc.upi_share,
    ROUND(uc.upi_share_change, 2) AS upi_share_change
FROM channel_share cs
JOIN upi_change uc
    ON cs.txn_year = uc.txn_year
    AND cs.age_group = uc.age_group
ORDER BY cs.txn_year, cs.age_group, cs.channel;
-- Q14 
--     Identify merchants (non-null) with the highest total spend and the number of distinct
--     customers who spent there. Show the top 5 merchants per category using ROW_NUMBER.
-- >>> Write your query below
WITH merchant_spend AS (
    SELECT
        t.category,
        t.merchant,
        SUM(t.amount) AS total_spend,
        COUNT(DISTINCT a.customer_id) AS total_customers
    FROM transactions t
    JOIN accounts a
        ON t.account_id = a.account_id
    WHERE t.merchant IS NOT NULL
      AND t.txn_type = 'Debit'
    GROUP BY t.category, t.merchant),
ranked_merchants AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY category
            ORDER BY total_spend DESC
        ) AS rn
    FROM merchant_spend)
SELECT
    category,
    merchant,
    total_spend,
    total_customers
FROM ranked_merchants
WHERE rn <= 5
ORDER BY category, rn;

-- Q15 
--     Compute for each customer the total balance across all active accounts, rank them using
--     NTILE(10), and show the average credit score and income per decile to test whether balances
--     align with income.
-- >>> Write your query below
-- Assumption: Customers without active accounts
-- are included with zero active balance.

WITH customer_balances AS (
    SELECT
        c.customer_id,
        c.annual_income,
        c.credit_score,
        COALESCE(SUM(a.balance), 0) AS total_balance
    FROM customers c
    LEFT JOIN accounts a
        ON c.customer_id = a.customer_id
        AND a.status = 'Active'
    GROUP BY
        c.customer_id,
        c.annual_income,
        c.credit_score),
balance_deciles AS (
    SELECT *,
        NTILE(10) OVER (
            ORDER BY total_balance DESC, customer_id
        ) AS balance_decile
    FROM customer_balances)
SELECT
    balance_decile,
    COUNT(*) AS total_customers,
    ROUND(MIN(total_balance), 2) AS min_balance,
    ROUND(MAX(total_balance), 2) AS max_balance,
    ROUND(AVG(total_balance), 2) AS avg_balance,
    ROUND(AVG(annual_income), 2) AS avg_annual_income,
    ROUND(AVG(credit_score), 2) AS avg_credit_score
FROM balance_deciles
GROUP BY balance_decile
ORDER BY balance_decile;

-- Q16 
--     Roll-rate analysis: for each loan, order instalments by due_date and calculate how many
--     loans moved from On Time to Late, Late to Missed and Missed to Missed between consecutive
--     instalments (transition matrix using LAG).
-- >>> Write your query below

WITH payment_sequence AS (
    SELECT
        loan_id,
        payment_id,
        due_date,
        payment_status AS current_status,
        LAG(payment_status) OVER (
            PARTITION BY loan_id
            ORDER BY due_date, payment_id
        ) AS previous_status
    FROM loan_payments),
transition_summary AS (
    SELECT
        previous_status,
        current_status,
        COUNT(*) AS transition_count,
        COUNT(DISTINCT loan_id) AS loans_affected
    FROM payment_sequence
    WHERE previous_status IS NOT NULL
    GROUP BY previous_status, current_status),
roll_rates AS (
    SELECT *,
        transition_count * 100.0 /
            SUM(transition_count) OVER (
                PARTITION BY previous_status
            ) AS roll_rate
    FROM transition_summary)
SELECT
    previous_status,
    current_status,
    transition_count,
    loans_affected,
    ROUND(roll_rate, 2) AS roll_rate_pct
FROM roll_rates
ORDER BY previous_status, current_status;

-- Q17 
--     Customer 360 view: one row per customer with total balance, 2023 credits and debits, number
--     of flagged transactions, active loans, outstanding principal estimate, share of late
--     payments and a risk flag (High if flagged txns >= 2 OR missed payments >= 2 OR stress
--     months >= 3).
-- >>> Write your query below
WITH txn AS (
    SELECT a.customer_id,
           SUM(CASE WHEN YEAR(txn_date)=2023 AND txn_type='Credit' THEN amount ELSE 0 END) AS total_credits,
           SUM(CASE WHEN YEAR(txn_date)=2023 AND txn_type='Debit' THEN amount ELSE 0 END) AS total_debits,
           SUM(is_flagged) AS flagged_transactions
    FROM accounts a
    JOIN transactions t ON a.account_id=t.account_id
    GROUP BY a.customer_id),
loan AS (
    SELECT customer_id,
           SUM(loan_status='Active') AS active_loans,
           SUM(principal) AS outstanding_principal
    FROM loans
    WHERE loan_status IN ('Active','Defaulted')
    GROUP BY customer_id),
payment AS (
    SELECT l.customer_id,
           AVG(payment_status IN ('Late','Missed')) AS late_payment_share,
           SUM(payment_status='Missed') AS missed_payments
    FROM loans l
    JOIN loan_payments p ON l.loan_id=p.loan_id
    GROUP BY l.customer_id)
SELECT c.customer_name,
       COALESCE(a.total_balance,0) AS total_balance,
       COALESCE(t.total_credits,0) AS total_credits_2023,
       COALESCE(t.total_debits,0) AS total_debits_2023,
       COALESCE(t.flagged_transactions,0) AS flagged_transactions,
       COALESCE(l.active_loans,0) AS active_loans,
       COALESCE(l.outstanding_principal,0) AS outstanding_principal,
       COALESCE(p.late_payment_share,0) AS late_payment_share,
       CASE WHEN t.flagged_transactions>=2
              OR p.missed_payments>=2
            THEN 'High' ELSE 'Normal' END AS risk_flag
FROM customers c
LEFT JOIN (
    SELECT customer_id, SUM(balance) AS total_balance
    FROM accounts WHERE status='Active'
    GROUP BY customer_id
) a ON c.customer_id=a.customer_id
LEFT JOIN txn t ON c.customer_id=t.customer_id
LEFT JOIN loan l ON c.customer_id=l.customer_id
LEFT JOIN payment p ON c.customer_id=p.customer_id;