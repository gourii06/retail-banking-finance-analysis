# 🏦 Retail Banking & Finance Analysis (2021–2023)

**End-to-End SQL Portfolio Project** · Prepared by **Gouri Gupta** · SQL | Data Analytics

A financial-health review of a retail bank's customers, accounts, transactions and loan book, built entirely in SQL to answer real business questions for the bank's **risk** and **growth** teams.

📊 **[View the Presentation (PDF)](Retail%20Banking%20Project/presentation/Retail%20Banking%20Finance%20Analysis.pdf)** · 💻 **[View the SQL Queries](Retail%20Banking%20Project/sql/analysis_queries.sql)** · 🎬 **[Watch the Project Video](Retail%20Banking%20Project/video/Retail%20Banking%20Finance%20Analysis.mp4)**

---

## 📌 Business Context

A retail bank wants a financial-health review of its customers, accounts, transactions and loan book (2021-2023, INR).

The goal is to find customer segments, spending behaviour, fraud patterns, credit risk and branch performance, and recommend actions for the risk and growth teams.
📌 Note: This project uses a synthetic (simulated) dataset created for learning and portfolio purposes. It does not represent any real bank, branch or customer.
---

## 🗂️ Database Tables

| Table | Description |
|---|---|
| `branches` | Bank branches |
| `customers` | Customer details |
| `accounts` | Customer accounts |
| `transactions` | Credits/Debits with Fraud Flag |
| `loans` | Loan details |
| `loan_payments` | Instalment Schedule and Status |

---

## 🛠️ Tools & SQL Concepts Used

- **Database:** MySQL
- **Concepts:** CTEs, Joins, Subqueries, `EXISTS` / `NOT EXISTS`, `CASE WHEN`, Aggregations
- **Window functions:** `LAG`, `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `NTILE`, `PERCENT_RANK`, running and moving averages

---

## ❓ Business Questions Solved

| # | Business Question |
|---|---|
| Q01 | Monthly inflow, outflow and net flow, with month-over-month change and a 3-month moving average |
| Q02 | Savings rate per customer for 2023, bucketed into High / Medium / Low savers by occupation |
| Q03 | Branch ranking by total balance, active accounts and average balance, with balance share and rank change |
| Q04 | Top 3 spending categories per occupation using `DENSE_RANK` |
| Q05 | Loan portfolio quality by loan type, with default rate for credit scores below 650 |
| Q06 | Portfolio at Risk (PAR) by loan type and credit-score band |
| Q07 | Fraud analysis: top 10 accounts by flagged transactions and top 10% volume (`PERCENT_RANK`) |
| Q08 | Customers under financial stress and their loan payment risk |
| Q09 | Dormancy risk: balance at risk by branch and account type |
| Q10 | Cross-sell opportunities ranked by income within each city |
| Q11 | Outstanding principal estimate using the standard EMI formula |
| Q12 | Late-payment pattern by credit-score band |
| Q13 | Channel migration: UPI share change by year and age group |
| Q14 | Top 5 merchants per category using `ROW_NUMBER` |
| Q15 | Balance deciles (`NTILE(10)`) vs income and credit score |
| Q16 | Roll-rate analysis: payment-status transitions using `LAG` |
| Q17 | Customer 360 view with a risk flag |

All queries are in [`sql/analysis_queries.sql`](Retail%20Banking%20Project/sql/analysis_queries.sql), and the output screenshots are in the [`outputs`](Retail%20Banking%20Project/outputs) folder.

---

## 💡 Key Insights

1. **Portfolio at Risk:** Business loans in the 600–699 band have the highest PAR (28.29%), followed by Personal loans below 600 (23.87%), so lower-score lending needs closer monitoring.
2. **Credit Score & Defaults:** Below a 650 credit score, Education (13.33%) and Personal (13.25%) loans default the most, supporting stricter approval checks.
3. **Repayment Behaviour:** Most loans return to On Time, but 22.22% of instalments after a Missed payment are Missed again: an early warning for collections.
4. **Dormancy Risk:** Kolkata Plaza (Fixed Deposits) and Indore Market (Savings) hold the most balance in accounts inactive for 90 days, so they come first for re-engagement.
5. **Cross-Sell Opportunity:** High-income Salary account holders with credit scores above 750 and no loans are low-risk prospects for loans and credit cards.

---

## ✅ Conclusion

The Finance Analysis project transformed raw banking data into meaningful business insights using SQL. It helped analyze customer behaviour, transaction trends, fraud patterns, loan performance, and credit risk.

Overall, the project demonstrates how data-driven analysis can support smarter financial decisions, improve risk management, and enhance banking operations.

---

## 📁 Repository Structure

```
├── README.md
└── Retail Banking Project/
    ├── sql/
    │   ├── schema_and_data.sql
    │   └── analysis_queries.sql
    ├── outputs/
    │   └── q01_output.png … q17_output.png
    ├── presentation/
    │   ├── Retail Banking Finance Analysis.pptx
    │   └── Retail Banking Finance Analysis.pdf
    └── video/
        └── Retail Banking Finance Analysis.mp4
```

---

## 👩‍💻 Author

**Gouri Gupta** · SQL | Data Analytics
🔗 https://www.linkedin.com/in/gouriigupta06?utm_source=share_via&utm_content=profile&utm_medium=member_android
