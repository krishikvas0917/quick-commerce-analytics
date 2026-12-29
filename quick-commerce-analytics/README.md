# Quick Commerce Analytics | MySQL

**Sales, delivery, customer, inventory and finance intelligence for a fictional Indian quick-commerce business.**

![Executive dashboard preview](assets/executive_dashboard.png)

> Portfolio case study using **reproducible synthetic data**. This is an independent fictional business model — not official Blinkit, Zepto or other company data.

## Business problem

A quick-commerce operator needs to understand whether revenue growth translates into contribution, which customers return, where delivery commitments are missed, which products need replenishment, and whether collected cash matches expected order revenue.

The project uses a normalized relational database and 32 analytical SQL queries to answer those questions. It covers the full workflow from data generation and ingestion to quality checks, financial views, reporting and recommendations.

## Executive summary

| Metric | 2025 result |
|---|---:|
| Placed orders | 50,000 |
| Delivered orders | 47,548 |
| Delivered order revenue | ₹2,23,89,834.40 |
| Average order value | ₹470.89 |
| Contribution (not net profit) | ₹45,05,713.43 |
| Contribution margin | 20.12% |
| Repeat-customer rate | 80.89% |
| On-time delivery rate | 44.92% |
| Closing stockout rate | 3.61% |
| Payment reconciliation exceptions | 187 (₹530 net variance) |

See [business findings](docs/business_insights.md) for evidence-backed recommendations and caveats. All results are calculated from the included data; the dashboard is a static visualization of query exports.

## Dataset

| Entity | Rows |
|---|---:|
| Customers | 10,000 |
| Stores | 30 |
| Products | 1,000 |
| Orders | 50,000 |
| Order items | 150,000 |
| Deliveries | 50,000 |
| Payments | 50,000 |
| Inventory | 30,000 |
| **Total** | **341,030** |

The dataset covers Delhi, Noida, Gurugram, Mumbai, Bengaluru and Hyderabad in 2025. Eight CSVs in `data/` include varying basket sizes, discounts, order cancellation, memberships, delivery times, fulfillment costs, refunds and inventory snapshot balances. No personally identifying information or actual commercial data is included.

[Data dictionary and KPI definitions](docs/data_dictionary.md)

## Relational design

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    STORES ||--o{ ORDERS : fulfils
    ORDERS ||--|{ ORDER_ITEMS : contains
    PRODUCTS ||--o{ ORDER_ITEMS : sold_as
    ORDERS ||--|| DELIVERIES : tracks
    ORDERS ||--|| PAYMENTS : reconciles
    STORES ||--o{ INVENTORY : stocks
    PRODUCTS ||--o{ INVENTORY : identifies
    CUSTOMERS {
        int customer_id PK
        string city
        date signup_date
    }
    STORES {
        int store_id PK
        string city
        int promise_minutes
    }
    PRODUCTS {
        int product_id PK
        string category
        decimal list_price
    }
    ORDERS {
        int order_id PK
        int customer_id FK
        int store_id FK
        date order_date
        decimal order_total
    }
    ORDER_ITEMS {
        int item_id PK
        int order_id FK
        int product_id FK
        int quantity
    }
    DELIVERIES {
        int delivery_id PK
        int order_id FK
        int actual_minutes
    }
    PAYMENTS {
        int payment_id PK
        int order_id FK
        decimal captured_amount
        decimal refunded_amount
    }
    INVENTORY {
        int store_id PK,FK
        int product_id PK,FK
        date snapshot_date PK
        int stock_on_hand
    }
```

The order-grain financial view pre-aggregates item lines before joining payments and deliveries, preventing fan-out and duplicated revenue. Natural data-quality checks, keys and secondary indexes are included.

## SQL analysis

| Area | Query file | Questions |
|---|---|---:|
| Sales & revenue | [01_sales.sql](queries/01_sales.sql) | 8 |
| Customer intelligence | [02_customer.sql](queries/02_customer.sql) | 8 |
| Delivery & inventory | [03_operations.sql](queries/03_operations.sql) | 8 |
| Finance & reconciliation | [04_finance.sql](queries/04_finance.sql) | 8 |

Techniques: joins, anti-joins, aggregations, conditional aggregation, CTEs, LAG, ROW_NUMBER, DENSE_RANK, NTILE, customer cohorts, payment variance, views, PKs/FKs, constraints and indexes.

A [query manifest](outputs/query_manifest.csv) maps every business question to its result file. The `outputs/` folder contains all 32 query result CSVs, the quality check results and reproducible validation report.

### Example: month-over-month revenue growth

```sql
WITH monthly AS (
    SELECT SUBSTR(order_date, 1, 7) AS month_key,
           SUM(order_total) AS revenue
    FROM v_order_financials
    WHERE order_status = 'Delivered'
    GROUP BY SUBSTR(order_date, 1, 7)
), previous AS (
    SELECT month_key, revenue,
           LAG(revenue) OVER (ORDER BY month_key) AS previous_revenue
    FROM monthly
)
SELECT month_key, ROUND(revenue, 2) AS revenue,
       ROUND(100.0 * (revenue - previous_revenue)
             / NULLIF(previous_revenue, 0), 2) AS mom_growth_pct
FROM previous
ORDER BY month_key;
```

## Run on MySQL 8.0.16+

The repository is designed for MySQL 8.0.16+ and includes scripts for the database schema, CSV loading, views, indexes, data-quality validation and analytics. Run commands from the extracted **repository root** (the directory containing `data/`). Use a new database; the schema and loader are not designed to overwrite existing data.

Prerequisites: a local or trusted MySQL Server 8.0.16+, MySQL command-line client and a database user authorized to create schemas and tables. MySQL Workbench is optional.

```bash
mysql -u root -p < sql/01_schema.sql
mysql --local-infile=1 -u root -p < sql/02_load_data.sql
mysql -u root -p < sql/03_views.sql
mysql -u root -p < sql/04_indexes.sql
mysql -u root -p < sql/05_quality_checks.sql
mysql -u root -p quick_commerce < queries/01_sales.sql
mysql -u root -p quick_commerce < queries/02_customer.sql
mysql -u root -p quick_commerce < queries/03_operations.sql
mysql -u root -p quick_commerce < queries/04_finance.sql
```

Replace `root` with your database username. Do not store credentials in the repository. The loader uses `LOAD DATA LOCAL INFILE`. The server must support and permit local infile; use it only with a trusted database server. If disabled by policy, import the CSVs via a trusted tool in dependency order (customers, stores, products, orders, order_items, deliveries, payments, inventory). Map empty cancellation reasons and actual delivery times to SQL NULL. Run the quality checks after loading.

In MySQL Workbench, open the SQL scripts in order and run the selected queries after choosing the `quick_commerce` schema.

### Reproducibility and offline validation

Python is optional. The dataset is already included, as are all query outputs. To reproduce or validate them without a database server:

```bash
python3 scripts/generate_data.py
python3 scripts/validate_and_export.py
python3 -m pip install -r requirements.txt
python3 scripts/render_dashboard.py
```

The tester loads all CSVs into an in-memory SQLite database, checks row counts, foreign keys, nine data-quality checks, order-grain uniqueness, and exact delivered revenue against source CSV totals; it runs all 32 portable analytical queries and exports result CSVs. SQLite may format decimals differently from MySQL. **A native MySQL server was unavailable in the development environment; the MySQL-specific loader and execution plan have not been integration-tested on a native server.** Run the MySQL scripts locally before publishing claims about MySQL execution.

## Dashboard

The included dashboard PNG is generated directly from exported query results. For Power BI Desktop, see the [dashboard build guide](docs/power_bi_guide.md) and import the corresponding output CSVs. No PBIX is included.

## Repository structure

```text
quick-commerce-analytics/
├── README.md
├── data/                  # eight generated CSV tables
├── sql/                   # schema, loader, views, indexes, checks
├── queries/               # 32 business questions across four domains
├── outputs/               # query results and verification reports
├── scripts/               # reproducible generation, validation, visualization
├── assets/                # dashboard preview
├── docs/                  # KPI definitions, findings, Power BI instructions
├── requirements.txt
└── .gitignore
```

## Limitations

The dataset is generated, not collected from operations. It includes deliberate reconciliation discrepancies and simulated seasonal and operational patterns. These findings demonstrate a method, not evidence about a real business. Contribution excludes fixed costs, tax, payment fees and overhead. Inventory is only a one-day snapshot, so the project cannot estimate historical turnover. Observational differences do not establish causation.

## Further practice

Use the [interview walkthrough](docs/interview_walkthrough.md) to explain the query design, financial definitions and data limitations. Review and customize the implementation before presenting it as part of your own portfolio.
