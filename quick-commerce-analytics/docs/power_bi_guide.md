# Recreate the dashboard in Power BI

The repository includes a static dashboard preview and CSVs generated from the SQL queries; no native .pbix file is included. Power BI Desktop is optional. The SQL project does not require it.

## Import

1. Open Power BI Desktop.
2. Get Data → Text/CSV; select the query result CSVs listed below from `outputs/`.
3. Set numeric columns to Whole Number or Decimal Number as appropriate. Treat `month_key` as text or create a first-of-month date in Power Query.
4. Rename each table with its business name, e.g. `Executive KPIs`, `Monthly Revenue`, `City Performance`.
5. These tables are already summarized at different grains; **do not join them indiscriminately**. For the summary-only dashboard, keep them separate and create visuals with each table's own fields. Cross-filtering between these summaries is not supported without carefully designed common dimensions.

| Visual | File | Fields |
|---|---|---|
| Revenue card | Q01 | order_revenue |
| Orders card | Q01 | delivered_orders |
| Contribution card | Q01 | contribution |
| Margin card | Q01 | contribution_pct |
| Trend line | Q02 | month_key, revenue |
| Revenue by city | Q04 | city, revenue |
| Categories | Q05 | category, net_sales, gross_profit |
| Customer membership | Q10 | membership, orders_per_buyer |
| Cohort heatmap (matrix) | Q14 | cohort_month, month_number, retention_pct |
| City SLA | Q17 | city, on_time_pct |
| Hourly capacity | Q19 | order_hour, placed_orders, late_pct |
| Stock health | Q22 | city, out_of_stock, low_stock |
| Monthly reconciliation | Q30 | month_key, variance, exception_count |

For a dynamic slicer-based model, import raw tables instead, configure one-to-many relationships and validate all measures against Q01. Use a calendar dimension for date filtering, and do not sum the order total across an order-items join. Enable only necessary relationship paths to avoid ambiguity.

Display INR, explain that lakh = 100,000, and label all charts as synthetic. Dates are fixed to 2025; no live refresh is required.
