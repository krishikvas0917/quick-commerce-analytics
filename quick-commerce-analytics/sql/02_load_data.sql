-- Run from repository root with mysql --local-infile=1 -u root -p
-- Your own trusted MySQL server must permit LOCAL INFILE. See README.
USE quick_commerce;

LOAD DATA LOCAL INFILE 'data/customers.csv' INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;

LOAD DATA LOCAL INFILE 'data/stores.csv' INTO TABLE stores
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;

LOAD DATA LOCAL INFILE 'data/products.csv' INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;

LOAD DATA LOCAL INFILE 'data/orders.csv' INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(order_id,customer_id,store_id,order_date,order_hour,order_status,@cancel_reason,item_total,delivery_fee,order_total)
SET cancel_reason = NULLIF(@cancel_reason,'');

LOAD DATA LOCAL INFILE 'data/order_items.csv' INTO TABLE order_items
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;

LOAD DATA LOCAL INFILE 'data/deliveries.csv' INTO TABLE deliveries
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
(delivery_id,order_id,delivery_status,promised_minutes,@actual_minutes,rider_cost)
SET actual_minutes = NULLIF(@actual_minutes,'');

LOAD DATA LOCAL INFILE 'data/payments.csv' INTO TABLE payments
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;

LOAD DATA LOCAL INFILE 'data/inventory.csv' INTO TABLE inventory
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n' IGNORE 1 LINES
;
