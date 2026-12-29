# Findings and business recommendations

All results are based on the reproducible **fictional 2025 dataset**. They demonstrate analytical reasoning, not conclusions about any real quick-commerce company.

| Finding | Evidence | Recommendation |
|---|---|---|
| ₹2.239 crore delivered order revenue, ₹45.06 lakh contribution (20.12% margin) | Q01, Q25 | Track contribution alongside top-line sales; do not label it net profit. |
| December revenue reached ₹25.01 lakh versus ₹13.45 lakh in January | Q02 | Review festive/year-end capacity, but validate the simulated seasonality with real data before planning. |
| Bengaluru led city revenue at ₹47.35 lakh | Q04 | Prioritize testing operational improvements in high-volume markets. |
| Staples generated ₹45.34 lakh in net merchandise sales, the leading category | Q05 | Protect staple SKU availability during peak demand. |
| 80.89% of 8,436 purchasing customers were repeat buyers; members averaged 7.08 orders versus 5.16 for non-members | Q09, Q10 | Test membership value propositions. The association is not proof that membership causes higher spending. |
| Only 44.92% of delivered orders met the order-specific SLA; Hyderabad had the lowest city SLA at 40.86% | Q17 | Target bottlenecks and review promise feasibility. Avoid rewarding teams merely for lengthening SLA targets. |
| Hour 20 had the most placed orders (5,297), while hour 21 had the highest late-delivery share (70.65%) | Q19 | Allocate staffing and riders across evening peak hours; investigate root causes. |
| 1,084 of 30,000 store-SKU pairs (3.61%) were stockouts at snapshot date | Q22 | Use Q23 to prioritize high recent demand items below reorder point; a single snapshot cannot prove persistent stockouts. |
| 187 deliberately seeded under-captures produced ₹530 total positive variance | Q29, Q30 | Review transaction-level differences, assign exception ownership and reconcile cash collections against expected order totals. |
| 2,452 orders were cancelled (4.90%); 679 were attributed to unavailable items | Q01, Q20 | Investigate substitution and availability workflows; avoid assuming the snapshot explains earlier cancellations. |

## Finance controls
- Use the order-level financial view rather than joining raw order and item tables when reporting revenue.
- Exclude cancelled orders from recognized revenue; account for actual refunds in cash reporting.
- Verify one payment and delivery record per order and compare order line totals with the header.
- Reconcile expected vs actual collections by month and order ID.
- Keep contribution and gross merchandise margin distinct.

## Limitations
Synthetic data includes modeled seasonality, membership effects, late-delivery patterns and payment exceptions. Differences reflect those assumptions. No real supplier, rider, customer or competitor data, no GST, no fixed expenses, no real delivery routing, and no inventory history are represented.
