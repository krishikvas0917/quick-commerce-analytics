-- Q17 delivery_sla | How often are delivered orders on time by city?
SELECT city,COUNT(*) AS delivered_orders,ROUND(AVG(actual_minutes),2) AS avg_delivery_minutes,
 SUM(CASE WHEN actual_minutes<=promised_minutes THEN 1 ELSE 0 END) AS on_time_orders,
 ROUND(100.0*SUM(CASE WHEN actual_minutes<=promised_minutes THEN 1 ELSE 0 END)/COUNT(*),2) AS on_time_pct
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY city ORDER BY on_time_pct ASC,city;

-- Q18 store_sla | Rank stores by lowest SLA compliance.
WITH metrics AS (
 SELECT store_id,store_name,city,COUNT(*) AS delivered_orders,
 ROUND(AVG(actual_minutes),2) AS avg_delivery_minutes,
 ROUND(100.0*SUM(CASE WHEN actual_minutes<=promised_minutes THEN 1 ELSE 0 END)/COUNT(*),2) AS on_time_pct
 FROM v_order_financials WHERE order_status='Delivered' GROUP BY store_id,store_name,city
)
SELECT DENSE_RANK() OVER(ORDER BY on_time_pct) AS risk_rank,metrics.*
FROM metrics ORDER BY risk_rank,store_id;

-- Q19 hourly_load | Which hours need capacity planning?
SELECT order_hour,COUNT(*) AS placed_orders,
 SUM(CASE WHEN order_status='Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
 ROUND(AVG(CASE WHEN order_status='Delivered' THEN actual_minutes END),2) AS avg_delivery_minutes,
 ROUND(100.0*SUM(CASE WHEN order_status='Delivered' AND actual_minutes>promised_minutes THEN 1 ELSE 0 END)/
 NULLIF(SUM(CASE WHEN order_status='Delivered' THEN 1 ELSE 0 END),0),2) AS late_pct
FROM v_order_financials GROUP BY order_hour ORDER BY order_hour;

-- Q20 cancellation_reasons | Why are orders cancelled?
SELECT cancel_reason,COUNT(*) AS cancelled_orders,
 ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER(),2) AS share_pct
FROM orders WHERE order_status='Cancelled'
GROUP BY cancel_reason ORDER BY cancelled_orders DESC,cancel_reason;

-- Q21 cancellation_by_store | Which stores have unusually high cancellation rates?
WITH rates AS (
 SELECT s.store_id,s.store_name,s.city,COUNT(*) AS placed_orders,
 SUM(CASE WHEN o.order_status='Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
 FROM stores s JOIN orders o ON s.store_id=o.store_id
 GROUP BY s.store_id,s.store_name,s.city
), overall AS (
 SELECT 1.0*SUM(cancelled_orders)/SUM(placed_orders) AS company_rate FROM rates
)
SELECT store_id,store_name,city,placed_orders,cancelled_orders,
 ROUND(100.0*cancelled_orders/placed_orders,2) AS cancel_pct,
 ROUND(100.0*(1.0*cancelled_orders/placed_orders-company_rate),2) AS pp_above_company
FROM rates CROSS JOIN overall WHERE 1.0*cancelled_orders/placed_orders>company_rate
ORDER BY pp_above_company DESC,store_id;

-- Q22 stock_health | How many store-SKU combinations are out of stock or below reorder point?
SELECT s.city,COUNT(*) AS sku_locations,
 SUM(CASE WHEN i.stock_on_hand=0 THEN 1 ELSE 0 END) AS out_of_stock,
 SUM(CASE WHEN i.stock_on_hand>0 AND i.stock_on_hand<=i.reorder_point THEN 1 ELSE 0 END) AS low_stock,
 ROUND(100.0*SUM(CASE WHEN i.stock_on_hand=0 THEN 1 ELSE 0 END)/COUNT(*),2) AS stockout_pct
FROM inventory i JOIN stores s ON i.store_id=s.store_id
WHERE i.snapshot_date='2025-12-31' GROUP BY s.city ORDER BY stockout_pct DESC,s.city;

-- Q23 reorder_priority | Prioritize low-stock items using recent 30-day delivered sales.
WITH recent_sales AS (
 SELECT store_id,product_id,SUM(quantity) AS units_30d
 FROM v_delivered_items WHERE order_date BETWEEN '2025-12-02' AND '2025-12-31'
 GROUP BY store_id,product_id
)
SELECT i.store_id,s.store_name,p.product_id,p.product_name,p.category,i.stock_on_hand,i.reorder_point,
 COALESCE(r.units_30d,0) AS units_30d,
 CASE WHEN i.stock_on_hand=0 THEN 'Stockout' ELSE 'Low stock' END AS priority_status
FROM inventory i JOIN stores s ON i.store_id=s.store_id JOIN products p ON i.product_id=p.product_id
LEFT JOIN recent_sales r ON i.store_id=r.store_id AND i.product_id=r.product_id
WHERE i.snapshot_date='2025-12-31' AND i.stock_on_hand<=i.reorder_point
ORDER BY units_30d DESC,i.stock_on_hand,i.store_id,p.product_id LIMIT 30;

-- Q24 category_stockouts | Which categories have the highest stockout rate?
SELECT p.category,COUNT(*) AS sku_locations,
 SUM(CASE WHEN i.stock_on_hand=0 THEN 1 ELSE 0 END) AS stockouts,
 ROUND(100.0*SUM(CASE WHEN i.stock_on_hand=0 THEN 1 ELSE 0 END)/COUNT(*),2) AS stockout_pct
FROM inventory i JOIN products p ON i.product_id=p.product_id
WHERE i.snapshot_date='2025-12-31' GROUP BY p.category ORDER BY stockout_pct DESC,p.category;
