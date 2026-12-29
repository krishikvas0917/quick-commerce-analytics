-- Q25 profit_bridge | Bridge delivered gross merchandise sales to contribution.
SELECT ROUND(SUM(gross_sales),2) AS gross_merchandise_sales,
 ROUND(SUM(discounts),2) AS item_discounts,ROUND(SUM(net_sales),2) AS net_merchandise_sales,
 ROUND(SUM(cogs),2) AS cogs,ROUND(SUM(net_sales-cogs),2) AS gross_merchandise_profit,
 ROUND(SUM(delivery_fee),2) AS delivery_fee_revenue,ROUND(SUM(rider_cost),2) AS rider_cost,
 ROUND(SUM(contribution),2) AS contribution,
 ROUND(100.0*SUM(contribution)/NULLIF(SUM(order_total),0),2) AS contribution_pct
FROM v_order_financials WHERE order_status='Delivered';

-- Q26 store_profitability | Rank stores by contribution and show their margin.
SELECT store_id,store_name,city,COUNT(*) AS delivered_orders,
 ROUND(SUM(order_total),2) AS revenue,ROUND(SUM(contribution),2) AS contribution,
 ROUND(100.0*SUM(contribution)/NULLIF(SUM(order_total),0),2) AS contribution_pct,
 DENSE_RANK() OVER(ORDER BY SUM(contribution) DESC) AS profit_rank
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY store_id,store_name,city ORDER BY profit_rank,store_id;

-- Q27 negative_contribution | What share of delivered orders lose money on variable costs?
SELECT city,COUNT(*) AS delivered_orders,
 SUM(CASE WHEN contribution<0 THEN 1 ELSE 0 END) AS negative_orders,
 ROUND(100.0*SUM(CASE WHEN contribution<0 THEN 1 ELSE 0 END)/COUNT(*),2) AS negative_pct,
 ROUND(SUM(CASE WHEN contribution<0 THEN -contribution ELSE 0 END),2) AS contribution_loss
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY city ORDER BY contribution_loss DESC,city;

-- Q28 payment_summary | What was captured, refunded and retained by payment method?
SELECT payment_method,COUNT(*) AS payment_records,
 ROUND(SUM(captured_amount),2) AS captured,ROUND(SUM(refunded_amount),2) AS refunded,
 ROUND(SUM(captured_amount-refunded_amount),2) AS net_collections
FROM payments GROUP BY payment_method ORDER BY net_collections DESC,payment_method;

-- Q29 payment_reconciliation | Identify order-level differences between expected and actual net collections.
SELECT order_id,order_date,city,order_status,payment_method,payment_status,
 ROUND(CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END,2) AS expected_collections,
 ROUND(net_collections,2) AS actual_collections,
 ROUND((CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END)-net_collections,2) AS variance
FROM v_order_financials
WHERE ABS((CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END)-net_collections)>0.005
ORDER BY ABS((CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END)-net_collections) DESC,order_id;

-- Q30 reconciliation_summary | Quantify monthly cash collection variances and exceptions.
SELECT SUBSTR(order_date,1,7) AS month_key,
 ROUND(SUM(CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END),2) AS expected_collections,
 ROUND(SUM(net_collections),2) AS actual_collections,
 ROUND(SUM((CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END)-net_collections),2) AS variance,
 SUM(CASE WHEN ABS((CASE WHEN order_status='Delivered' THEN order_total ELSE 0 END)-net_collections)>0.005 THEN 1 ELSE 0 END) AS exception_count
FROM v_order_financials GROUP BY SUBSTR(order_date,1,7) ORDER BY month_key;

-- Q31 discount_bands | How do discount levels relate to merchandise margin?
SELECT CASE WHEN discounts=0 THEN 'No discount'
 WHEN 1.0*discounts/gross_sales<=0.05 THEN 'Up to 5%'
 WHEN 1.0*discounts/gross_sales<=0.10 THEN '>5% to 10%' ELSE '>10%' END AS discount_band,
 COUNT(*) AS delivered_orders,ROUND(SUM(net_sales),2) AS net_sales,
 ROUND(100.0*SUM(net_sales-cogs)/NULLIF(SUM(net_sales),0),2) AS gross_margin_pct,
 ROUND(AVG(contribution),2) AS avg_contribution
FROM v_order_financials WHERE order_status='Delivered'
GROUP BY CASE WHEN discounts=0 THEN 'No discount'
 WHEN 1.0*discounts/gross_sales<=0.05 THEN 'Up to 5%'
 WHEN 1.0*discounts/gross_sales<=0.10 THEN '>5% to 10%' ELSE '>10%' END
ORDER BY MIN(1.0*discounts/gross_sales);

-- Q32 refund_summary | Quantify refunds on cancelled orders by reason.
SELECT cancel_reason,COUNT(*) AS cancelled_orders,
 SUM(CASE WHEN payment_status='Refunded' THEN 1 ELSE 0 END) AS refunded_orders,
 ROUND(SUM(refunded_amount),2) AS amount_refunded
FROM v_order_financials WHERE order_status='Cancelled'
GROUP BY cancel_reason ORDER BY amount_refunded DESC,cancel_reason;
