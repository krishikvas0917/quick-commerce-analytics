USE quick_commerce;
-- Secondary indexes supporting date, store, status and product filtering.
CREATE INDEX idx_orders_date_status ON orders(order_date,order_status);
CREATE INDEX idx_orders_store_date ON orders(store_id,order_date);
CREATE INDEX idx_orders_customer_date ON orders(customer_id,order_date);
CREATE INDEX idx_items_product ON order_items(product_id);
CREATE INDEX idx_products_category ON products(category);
CREATE INDEX idx_inventory_product ON inventory(product_id);
-- Compare query plan before/after indexing (run separately as needed).
EXPLAIN SELECT order_id,order_total FROM orders
WHERE order_date >= '2025-10-01' AND order_date < '2025-11-01'
AND order_status='Delivered';
