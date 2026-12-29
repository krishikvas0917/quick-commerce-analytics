USE quick_commerce;

-- Order-grain fact view: pre-aggregate lines before joining one-to-one facts
-- to prevent inflated revenue or delivery cost.
CREATE VIEW v_order_financials AS
SELECT o.order_id,o.customer_id,o.store_id,o.order_date,o.order_hour,o.order_status,
       o.cancel_reason,s.city,s.store_name,c.membership,c.acquisition_channel,
       li.units,li.line_count,li.gross_sales,li.discounts,li.net_sales,li.cogs,
       o.delivery_fee,o.order_total,d.promised_minutes,d.actual_minutes,d.rider_cost,
       p.payment_method,p.payment_status,p.captured_amount,p.refunded_amount,
       p.captured_amount-p.refunded_amount AS net_collections,
       CASE WHEN o.order_status='Delivered'
            THEN li.net_sales+o.delivery_fee-li.cogs-d.rider_cost ELSE 0 END AS contribution
FROM orders o
JOIN stores s ON o.store_id=s.store_id
JOIN customers c ON o.customer_id=c.customer_id
JOIN (
 SELECT order_id,SUM(quantity) AS units,COUNT(*) AS line_count,
        SUM(quantity*unit_price) AS gross_sales,SUM(line_discount) AS discounts,
        SUM(quantity*unit_price-line_discount) AS net_sales,
        SUM(quantity*unit_cost) AS cogs
 FROM order_items GROUP BY order_id
) li ON o.order_id=li.order_id
JOIN deliveries d ON o.order_id=d.order_id
JOIN payments p ON o.order_id=p.order_id;

CREATE VIEW v_delivered_items AS
SELECT i.order_id,o.order_date,o.store_id,o.customer_id,p.product_id,p.product_name,
       p.category,i.quantity,i.unit_price,i.unit_cost,i.line_discount,
       i.quantity*i.unit_price-i.line_discount AS net_sales,
       i.quantity*i.unit_cost AS cogs
FROM order_items i JOIN orders o ON i.order_id=o.order_id
JOIN products p ON i.product_id=p.product_id
WHERE o.order_status='Delivered';
