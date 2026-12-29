-- Quick Commerce Analytics | MySQL 8.0.16+ (CHECK constraints enforced)
-- Run once against a new database.
CREATE DATABASE IF NOT EXISTS quick_commerce;
USE quick_commerce;

CREATE TABLE customers (
 customer_id INT PRIMARY KEY,
 city VARCHAR(30) NOT NULL,
 signup_date DATE NOT NULL,
 membership VARCHAR(20) NOT NULL CHECK (membership IN ('Member','Non-member')),
 acquisition_channel VARCHAR(30) NOT NULL
);
CREATE TABLE stores (
 store_id INT PRIMARY KEY,
 store_name VARCHAR(60) NOT NULL UNIQUE,
 city VARCHAR(30) NOT NULL,
 zone VARCHAR(15) NOT NULL,
 promise_minutes INT NOT NULL CHECK (promise_minutes > 0)
);
CREATE TABLE products (
 product_id INT PRIMARY KEY,
 product_name VARCHAR(80) NOT NULL UNIQUE,
 category VARCHAR(40) NOT NULL,
 brand VARCHAR(30) NOT NULL,
 list_price DECIMAL(10,2) NOT NULL CHECK (list_price > 0),
 unit_cost DECIMAL(10,2) NOT NULL CHECK (unit_cost >= 0 AND unit_cost <= list_price)
);
CREATE TABLE orders (
 order_id INT PRIMARY KEY,
 customer_id INT NOT NULL,
 store_id INT NOT NULL,
 order_date DATE NOT NULL,
 order_hour INT NOT NULL CHECK (order_hour BETWEEN 0 AND 23),
 order_status VARCHAR(15) NOT NULL CHECK (order_status IN ('Delivered','Cancelled')),
 cancel_reason VARCHAR(40),
 item_total DECIMAL(12,2) NOT NULL CHECK (item_total >= 0),
 delivery_fee DECIMAL(10,2) NOT NULL CHECK (delivery_fee >= 0),
 order_total DECIMAL(12,2) NOT NULL CHECK (order_total = item_total + delivery_fee),
 FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
 FOREIGN KEY (store_id) REFERENCES stores(store_id)
);
CREATE TABLE order_items (
 item_id INT PRIMARY KEY,
 order_id INT NOT NULL,
 product_id INT NOT NULL,
 quantity INT NOT NULL CHECK (quantity > 0),
 unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price > 0),
 unit_cost DECIMAL(10,2) NOT NULL CHECK (unit_cost >= 0 AND unit_cost <= unit_price),
 line_discount DECIMAL(10,2) NOT NULL CHECK (line_discount >= 0 AND line_discount <= quantity*unit_price),
 UNIQUE (order_id,product_id),
 FOREIGN KEY (order_id) REFERENCES orders(order_id),
 FOREIGN KEY (product_id) REFERENCES products(product_id)
);
CREATE TABLE deliveries (
 delivery_id INT PRIMARY KEY,
 order_id INT NOT NULL UNIQUE,
 delivery_status VARCHAR(15) NOT NULL CHECK (delivery_status IN ('Delivered','Cancelled')),
 promised_minutes INT NOT NULL CHECK (promised_minutes > 0),
 actual_minutes INT CHECK (actual_minutes > 0),
 rider_cost DECIMAL(10,2) NOT NULL CHECK (rider_cost >= 0),
 CHECK ((delivery_status = 'Delivered' AND actual_minutes IS NOT NULL)
    OR (delivery_status = 'Cancelled' AND actual_minutes IS NULL)),
 FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
CREATE TABLE payments (
 payment_id INT PRIMARY KEY,
 order_id INT NOT NULL UNIQUE,
 payment_method VARCHAR(25) NOT NULL,
 payment_status VARCHAR(15) NOT NULL CHECK (payment_status IN ('Settled','Refunded','Failed')),
 captured_amount DECIMAL(12,2) NOT NULL CHECK (captured_amount >= 0),
 refunded_amount DECIMAL(12,2) NOT NULL CHECK (refunded_amount >= 0 AND refunded_amount <= captured_amount),
 FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
CREATE TABLE inventory (
 store_id INT NOT NULL,
 product_id INT NOT NULL,
 snapshot_date DATE NOT NULL,
 stock_on_hand INT NOT NULL CHECK (stock_on_hand >= 0),
 reorder_point INT NOT NULL CHECK (reorder_point > 0),
 PRIMARY KEY(store_id,product_id,snapshot_date),
 FOREIGN KEY (store_id) REFERENCES stores(store_id),
 FOREIGN KEY (product_id) REFERENCES products(product_id)
);
