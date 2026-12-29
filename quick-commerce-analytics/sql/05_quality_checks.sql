USE quick_commerce;
-- Every check below should return zero. Reconciliation exceptions are intentional
-- and are reported separately in Q29/Q30, not treated as invalid source records.
SELECT 'order_item_total_mismatch' AS check_name,COUNT(*) AS errors
FROM orders o JOIN (
 SELECT order_id,SUM(quantity*unit_price-line_discount) AS total FROM order_items GROUP BY order_id
) li ON o.order_id=li.order_id WHERE ABS(o.item_total-li.total)>0.005
UNION ALL
SELECT 'missing_order_items',COUNT(*) FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id=o.order_id)
UNION ALL
SELECT 'missing_delivery',COUNT(*) FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM deliveries d WHERE d.order_id=o.order_id)
UNION ALL
SELECT 'missing_payment',COUNT(*) FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM payments p WHERE p.order_id=o.order_id)
UNION ALL
SELECT 'customer_order_before_signup',COUNT(*) FROM orders o JOIN customers c ON o.customer_id=c.customer_id
WHERE o.order_date<c.signup_date
UNION ALL
SELECT 'store_city_mismatch',COUNT(*) FROM orders o JOIN customers c ON o.customer_id=c.customer_id
JOIN stores s ON o.store_id=s.store_id WHERE c.city<>s.city
UNION ALL
SELECT 'delivery_status_mismatch',COUNT(*) FROM orders o JOIN deliveries d ON o.order_id=d.order_id
WHERE o.order_status<>d.delivery_status
UNION ALL
SELECT 'invalid_cancel_reason',COUNT(*) FROM orders
WHERE (order_status='Cancelled' AND cancel_reason IS NULL) OR (order_status='Delivered' AND cancel_reason IS NOT NULL)
UNION ALL
SELECT 'invalid_payment_status',COUNT(*) FROM orders o JOIN payments p ON o.order_id=p.order_id
WHERE (o.order_status='Delivered' AND (p.payment_status<>'Settled' OR p.refunded_amount<>0))
OR (o.order_status='Cancelled' AND (p.payment_status='Settled' OR p.captured_amount<>p.refunded_amount));
