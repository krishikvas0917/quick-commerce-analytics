# Data dictionary

## Scope
All data are simulated, generated with a fixed seed (9042025). The business is fictional; no real customer names, contacts, payments, companies or stores are represented. All amounts use Indian rupees (INR). Transaction dates cover 2025; customer signups may predate 2025. Inventory is a single closing snapshot on 31 December 2025, not a longitudinal stock ledger.

## Table grains

| Table | Grain | Primary key | Records |
|---|---|---|---:|
| customers | One registered customer | customer_id | 10,000 |
| stores | One dark store | store_id | 30 |
| products | One SKU | product_id | 1,000 |
| orders | One placed order (delivered or cancelled) | order_id | 50,000 |
| order_items | One distinct SKU line per order | item_id | 150,000 |
| deliveries | One delivery record per placed order | delivery_id | 50,000 |
| payments | One payment summary per placed order | payment_id | 50,000 |
| inventory | One store/SKU/date balance | store_id, product_id, snapshot_date | 30,000 |

## Field definitions

- **customers:** customer_id (anonymous integer), city (service city), signup_date (ISO date), membership (Member or Non-member), acquisition_channel (Organic, Referral, Paid Search, Social, Partner).
- **stores:** store_id, store_name (fictional hub), city, zone, promise_minutes (standard SLA, 15 or 20).
- **products:** product_id, product_name (fictional SKU), category, brand (fictional label), list_price (reference INR selling price per unit), unit_cost (reference INR acquisition cost per unit).
- **orders:** order_id, customer_id (FK), store_id (FK), order_date (ISO date), order_hour (local 24-hour integer), order_status (Delivered or Cancelled), cancel_reason (blank/NULL for delivered), item_total (sum of discounted SKU values), delivery_fee (customer charge), order_total (item_total + delivery_fee). Cancelled orders record the quoted total, not recognized revenue.
- **order_items:** item_id, order_id (FK), product_id (FK), quantity, unit_price (historical INR list price), unit_cost (historical INR cost), line_discount (absolute INR discount for the whole line, not %). line net = quantity × unit_price − line_discount.
- **deliveries:** delivery_id, order_id (unique FK), delivery_status, promised_minutes, actual_minutes (NULL if cancelled), rider_cost (INR variable fulfillment cost; zero when cancelled).
- **payments:** payment_id, order_id (unique FK), payment_method, payment_status (Settled, Refunded or Failed), captured_amount (gross captured INR), refunded_amount (INR returned). A small set of delivered payments is deliberately short-captured to create reconciliation exceptions.
- **inventory:** store_id (FK), product_id (FK), snapshot_date (ISO date), stock_on_hand (units), reorder_point (minimum threshold, in units). Every store stocks each simulated SKU in the snapshot universe.

## Metric definitions

| Metric | Formula and scope |
|---|---|
| Placed orders | Count all orders |
| Delivered orders | Count status = Delivered |
| Cancellation rate | Cancelled orders ÷ placed orders |
| Gross merchandise sales | Delivered item quantity × unit price |
| Net merchandise sales | Gross merchandise sales − item discounts |
| Delivered order revenue | Net merchandise sales + delivery fees, delivered orders only |
| AOV | Delivered order revenue ÷ delivered orders |
| COGS | Delivered quantity × historical unit cost |
| Gross merchandise profit | Net merchandise sales − COGS |
| Contribution | Delivered order revenue − COGS − rider cost |
| Contribution margin | Contribution ÷ delivered order revenue |
| On-time delivery | Actual minutes ≤ promised minutes, delivered orders only |
| Repeat-customer rate | Customers with ≥2 delivered orders ÷ customers with ≥1 delivered order |
| Stockout rate | Store/SKU pairs with stock_on_hand = 0 ÷ all snapshot pairs |
| Low stock | Positive stock ≤ reorder point; excludes stockouts |
| Net collections | Captured INR − refunded INR, all payment records |
| Reconciliation variance | Expected collections (delivered order total; zero for cancellations) − net collections |
| Cohort retention | Active buyers in a month ÷ initial first-purchase cohort size |

Contribution is **not net profit**: taxes, rent, salaries, payment processing fees, fixed overhead, inventory shrinkage and other costs are not modeled. The dataset cannot support causal attribution or true inventory turnover; customer revenue is observed, not predicted lifetime value.
