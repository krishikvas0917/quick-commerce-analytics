-- Q09 repeat_customer_rate | What share of purchasing customers placed 2+ delivered orders?
WITH per_customer AS (
 SELECT customer_id,COUNT(*) AS delivered_orders FROM orders
 WHERE order_status='Delivered' GROUP BY customer_id
)
SELECT COUNT(*) AS purchasing_customers,
 SUM(CASE WHEN delivered_orders>=2 THEN 1 ELSE 0 END) AS repeat_customers,
 ROUND(100.0*SUM(CASE WHEN delivered_orders>=2 THEN 1 ELSE 0 END)/COUNT(*),2) AS repeat_customer_pct
FROM per_customer;

-- Q10 customer_membership | How does membership relate to purchasing and revenue?
WITH customer_sales AS (
 SELECT customer_id,COUNT(*) AS delivered_orders,SUM(order_total) AS revenue
 FROM orders WHERE order_status='Delivered' GROUP BY customer_id
)
SELECT c.membership,COUNT(*) AS registered_customers,
 COUNT(cs.customer_id) AS purchasing_customers,
 ROUND(100.0*COUNT(cs.customer_id)/COUNT(*),2) AS activation_pct,
 ROUND(1.0*SUM(COALESCE(cs.delivered_orders,0))/NULLIF(COUNT(cs.customer_id),0),2) AS orders_per_buyer,
 ROUND(SUM(COALESCE(cs.revenue,0)),2) AS revenue
FROM customers c LEFT JOIN customer_sales cs ON c.customer_id=cs.customer_id
GROUP BY c.membership ORDER BY revenue DESC;

-- Q11 customer_acquisition | Which acquisition channels attract active repeat buyers?
WITH customer_sales AS (
 SELECT customer_id,COUNT(*) AS delivered_orders,SUM(order_total) AS revenue
 FROM orders WHERE order_status='Delivered' GROUP BY customer_id
)
SELECT c.acquisition_channel,COUNT(*) AS registered_customers,COUNT(cs.customer_id) AS purchasing_customers,
 ROUND(100.0*COUNT(cs.customer_id)/COUNT(*),2) AS activation_pct,
 ROUND(100.0*SUM(CASE WHEN cs.delivered_orders>=2 THEN 1 ELSE 0 END)/NULLIF(COUNT(cs.customer_id),0),2) AS repeat_pct,
 ROUND(SUM(COALESCE(cs.revenue,0)),2) AS revenue
FROM customers c LEFT JOIN customer_sales cs ON c.customer_id=cs.customer_id
GROUP BY c.acquisition_channel ORDER BY revenue DESC;

-- Q12 top_customers | Which customers generate the highest observed revenue?
SELECT customer_id,city,COUNT(*) AS delivered_orders,
 ROUND(SUM(order_total),2) AS observed_revenue,ROUND(SUM(contribution),2) AS contribution,
 MAX(order_date) AS last_order_date
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY customer_id,city ORDER BY observed_revenue DESC,customer_id LIMIT 20;

-- Q13 rfm_segments | Segment purchasing customers by relative recency, frequency and monetary value.
-- NTILE uses deterministic customer_id tie-breaking; not a predictive CLV model.
WITH base AS (
 SELECT customer_id,MAX(order_date) AS last_order_date,COUNT(*) AS frequency,SUM(order_total) AS monetary
 FROM orders WHERE order_status='Delivered' GROUP BY customer_id
), scores AS (
 SELECT *,NTILE(5) OVER(ORDER BY last_order_date,customer_id) AS r,
 NTILE(5) OVER(ORDER BY frequency,customer_id) AS f,
 NTILE(5) OVER(ORDER BY monetary,customer_id) AS m FROM base
), segments AS (
 SELECT *,CASE WHEN r>=4 AND f>=4 AND m>=4 THEN 'Champions'
 WHEN r<=2 AND f>=4 THEN 'At Risk'
 WHEN r>=4 AND f<=2 THEN 'New / Promising'
 WHEN f>=4 THEN 'Loyal'
 ELSE 'Other' END AS segment FROM scores
)
SELECT segment,COUNT(*) AS customers,ROUND(SUM(monetary),2) AS revenue,
 ROUND(AVG(monetary),2) AS avg_revenue,ROUND(AVG(frequency),2) AS avg_orders
FROM segments GROUP BY segment ORDER BY revenue DESC,segment;

-- Q14 cohort_retention | What share of each first-purchase cohort returns in later months?
WITH first_purchase AS (
 SELECT customer_id,SUBSTR(MIN(order_date),1,7) AS cohort_month
 FROM orders WHERE order_status='Delivered' GROUP BY customer_id
), cohort_size AS (
 SELECT cohort_month,COUNT(*) AS cohort_customers FROM first_purchase GROUP BY cohort_month
), activity AS (
 SELECT DISTINCT customer_id,SUBSTR(order_date,1,7) AS activity_month
 FROM orders WHERE order_status='Delivered'
), retained AS (
 SELECT f.cohort_month,a.activity_month,COUNT(*) AS active_customers
 FROM first_purchase f JOIN activity a ON f.customer_id=a.customer_id
 GROUP BY f.cohort_month,a.activity_month
)
SELECT r.cohort_month,r.activity_month,
 (SUBSTR(r.activity_month,1,4)-SUBSTR(r.cohort_month,1,4))*12+
 (SUBSTR(r.activity_month,6,2)-SUBSTR(r.cohort_month,6,2)) AS month_number,
 s.cohort_customers,r.active_customers,
 ROUND(100.0*r.active_customers/s.cohort_customers,2) AS retention_pct
FROM retained r JOIN cohort_size s ON r.cohort_month=s.cohort_month
ORDER BY r.cohort_month,month_number;

-- Q15 dormant_high_value | Which high-value customers purchased earlier but not in Q4?
SELECT customer_id,COUNT(*) AS delivered_orders,ROUND(SUM(order_total),2) AS observed_revenue,
 MAX(order_date) AS last_order_date
FROM orders WHERE order_status='Delivered'
GROUP BY customer_id
HAVING SUM(order_total)>=3000 AND MAX(order_date)<'2025-10-01'
ORDER BY observed_revenue DESC,customer_id LIMIT 30;

-- Q16 unconverted_customers | Which channels have customers with no delivered order?
SELECT acquisition_channel,COUNT(*) AS never_purchased
FROM customers c
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.customer_id=c.customer_id AND o.order_status='Delivered')
GROUP BY acquisition_channel ORDER BY never_purchased DESC,acquisition_channel;
