# Project walkthrough and interview preparation

Before presenting this project publicly, run it locally, review the queries, understand the assumptions, and customize the README with your own analysis. The dataset and starter implementation are generated; do not claim to have collected real company data or independently authored work you have not reviewed.

## 60-second overview

This case study models a fictional Indian quick-commerce operation with eight related tables and 341,030 records. The objective is to connect sales and operating performance to finance: delivered order revenue, contribution, payment reconciliation, customer retention, SLA and inventory risk. An order-grain view aggregates item lines before joining one-to-one deliveries and payments, avoiding double-counted revenue. Thirty-two SQL queries use joins, CTEs, window functions and conditional aggregation to answer business questions. Using the simulated dataset, the dashboard reports ₹2.239 crore in delivered order revenue and 20.12% contribution margin. A reconciliation exercise identifies 187 deliberately seeded differences worth ₹530. The recommendations are analytical examples, not real company findings.

## Questions to practice

1. Why is the orders-to-order_items relationship one-to-many? How could joining it inflate a revenue sum?
2. Why exclude cancelled orders from recognized order revenue, but include their payments in collection analysis?
3. Explain how Q29 computes expected collections, actual collections and the variance.
4. Explain contribution versus gross merchandise profit and net profit. Which costs are not modeled?
5. How does Q03 use LAG? Why is the first month growth NULL?
6. Why use a LEFT JOIN for Q10? What would happen to customers with no purchases using an INNER JOIN?
7. How are cohorts established in Q14? Why is a first purchase cohort not the same as signup cohort?
8. Compare ROW_NUMBER, DENSE_RANK and NTILE in this implementation.
9. Why calculate delivery SLA using the individual promised minutes rather than a universal threshold?
10. What makes the inventory data a snapshot, and why can it not establish historical turnover?
11. How would you use EXPLAIN to evaluate an index on order_date and order_status?
12. What data and validation would be needed before making causal claims or forecasting true profitability?

## Evidence to show

- Q01 executive KPI results, validated against the CSV order total.
- Q17 city SLA and Q19 hourly load.
- Q25 contribution bridge and Q29 payment exceptions.
- Q14 cohort retention.
- Q23 reorder priorities.
- Quality-check CSV and validation report.
