-- Q01 executive_kpis | What are the headline business KPIs for 2025?
SELECT COUNT(*) AS placed_orders,
 SUM(CASE WHEN order_status='Delivered' THEN 1 ELSE 0 END) AS delivered_orders,
 SUM(CASE WHEN order_status='Cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
 ROUND(100.0*SUM(CASE WHEN order_status='Cancelled' THEN 1 ELSE 0 END)/COUNT(*),2) AS cancellation_pct,
 ROUND(SUM(CASE WHEN order_status='Delivered' THEN net_sales ELSE 0 END),2) AS net_merchandise_sales,
 ROUND(SUM(CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END),2) AS order_revenue,
 ROUND(AVG(CASE WHEN order_status='Delivered' THEN order_total END),2) AS avg_order_value,
 ROUND(SUM(contribution),2) AS contribution,
 ROUND(100.0*SUM(contribution)/NULLIF(SUM(CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END),0),2) AS contribution_pct
FROM v_order_financials;

-- Q02 monthly_revenue | How did delivered revenue evolve month by month?
SELECT SUBSTR(order_date,1,7) AS month_key,COUNT(*) AS delivered_orders,
 ROUND(SUM(order_total),2) AS revenue,ROUND(SUM(contribution),2) AS contribution,
 ROUND(AVG(order_total),2) AS avg_order_value
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY SUBSTR(order_date,1,7) ORDER BY month_key;

-- Q03 month_over_month_growth | What is monthly revenue growth?
WITH monthly AS (
 SELECT SUBSTR(order_date,1,7) AS month_key,SUM(order_total) AS revenue
 FROM v_order_financials WHERE order_status='Delivered' GROUP BY SUBSTR(order_date,1,7)
), previous AS (
 SELECT month_key,revenue,LAG(revenue) OVER(ORDER BY month_key) AS previous_revenue FROM monthly
)
SELECT month_key,ROUND(revenue,2) AS revenue,ROUND(previous_revenue,2) AS previous_revenue,
 ROUND(100.0*(revenue-previous_revenue)/NULLIF(previous_revenue,0),2) AS mom_growth_pct
FROM previous ORDER BY month_key;

-- Q04 city_performance | Which cities lead on delivered revenue and margin?
SELECT city,COUNT(*) AS delivered_orders,ROUND(SUM(order_total),2) AS revenue,
 ROUND(AVG(order_total),2) AS avg_order_value,ROUND(SUM(contribution),2) AS contribution,
 ROUND(100.0*SUM(contribution)/NULLIF(SUM(order_total),0),2) AS contribution_pct
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY city ORDER BY revenue DESC,city;

-- Q05 revenue_by_category | Which categories generate revenue and gross profit?
SELECT category,SUM(quantity) AS units,ROUND(SUM(net_sales),2) AS net_sales,
 ROUND(SUM(net_sales-cogs),2) AS gross_profit,
 ROUND(100.0*SUM(net_sales-cogs)/NULLIF(SUM(net_sales),0),2) AS gross_margin_pct
FROM v_delivered_items GROUP BY category ORDER BY net_sales DESC,category;

-- Q06 top_products | What are the top 15 SKUs by net merchandise sales?
SELECT product_id,product_name,category,SUM(quantity) AS units,
 ROUND(SUM(net_sales),2) AS net_sales,ROUND(SUM(net_sales-cogs),2) AS gross_profit
FROM v_delivered_items GROUP BY product_id,product_name,category
ORDER BY net_sales DESC,product_id LIMIT 15;

-- Q07 category_product_ranking | What are the top three products in each category?
WITH product_sales AS (
 SELECT category,product_id,product_name,SUM(net_sales) AS net_sales
 FROM v_delivered_items GROUP BY category,product_id,product_name
), ranked AS (
 SELECT *,ROW_NUMBER() OVER(PARTITION BY category ORDER BY net_sales DESC,product_id) AS category_rank
 FROM product_sales
)
SELECT category,category_rank,product_id,product_name,ROUND(net_sales,2) AS net_sales
FROM ranked WHERE category_rank<=3 ORDER BY category,category_rank;

-- Q08 basket_size | How does basket size relate to average order value?
SELECT CASE WHEN units<=2 THEN '1-2' WHEN units<=5 THEN '3-5' WHEN units<=8 THEN '6-8' ELSE '9+' END AS basket_units,
 COUNT(*) AS delivered_orders,ROUND(AVG(order_total),2) AS avg_order_value,
 ROUND(AVG(contribution),2) AS avg_contribution
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY CASE WHEN units<=2 THEN '1-2' WHEN units<=5 THEN '3-5' WHEN units<=8 THEN '6-8' ELSE '9+' END
ORDER BY MIN(units);
