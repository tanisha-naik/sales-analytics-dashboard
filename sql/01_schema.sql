-- Sales Analytics: schema (MySQL 8.0+)
-- Run order: 01_schema.sql -> 02_seed_data.sql -> 03_views_and_kpis.sql

CREATE DATABASE IF NOT EXISTS sales_analytics;
USE sales_analytics;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS web_sessions;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
  customer_id  INT PRIMARY KEY,
  full_name    VARCHAR(80)  NOT NULL,
  email        VARCHAR(120) NOT NULL,
  city         VARCHAR(40)  NOT NULL,
  signup_date  DATE         NOT NULL
);

CREATE TABLE products (
  product_id     INT PRIMARY KEY,
  product_name   VARCHAR(80)   NOT NULL,
  category       VARCHAR(40)   NOT NULL,
  unit_price     DECIMAL(10,2) NOT NULL,
  unit_cost      DECIMAL(10,2) NOT NULL,
  stock_qty      INT           NOT NULL,
  reorder_level  INT           NOT NULL
);

CREATE TABLE orders (
  order_id     INT PRIMARY KEY,
  customer_id  INT  NOT NULL,
  order_date   DATE NOT NULL,
  status       ENUM('Processing','Paid','Shipped','Delivered','Cancelled') NOT NULL,
  FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
  INDEX idx_orders_date (order_date),
  INDEX idx_orders_status (status)
);

CREATE TABLE order_items (
  order_item_id INT PRIMARY KEY,
  order_id      INT NOT NULL,
  product_id    INT NOT NULL,
  quantity      INT NOT NULL,
  unit_price    DECIMAL(10,2) NOT NULL,   -- price at time of sale
  FOREIGN KEY (order_id)   REFERENCES orders(order_id),
  FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- Daily website visits, used for conversion rate (orders / sessions)
CREATE TABLE web_sessions (
  session_date DATE PRIMARY KEY,
  sessions     INT NOT NULL
);
