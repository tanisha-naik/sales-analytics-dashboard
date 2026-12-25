-- Sales Analytics: reporting views + one query per dashboard tile (MySQL 8.0+)
USE sales_analytics;

-- Dashboard "as of" date. Use CURDATE() for live data.
SET @as_of = '2026-12-03';

-- Rules used everywhere:
--   * "Current period" = the 30 days ending @as_of; "previous period" = the 30 days before that
--   * Cancelled orders never count as sales
--   * Open orders = Processing, Paid or Shipped

/* ===================== VIEWS (Power BI / Excel read these) ===================== */

-- One row per order line (use for product, category, revenue and profit analysis)
CREATE OR REPLACE VIEW vw_sales_fact AS
SELECT oi.order_item_id, o.order_id, o.order_date, o.status,
       c.customer_id, c.full_name AS customer_name, c.city,
       p.product_id, p.product_name, p.category,
       oi.quantity, oi.unit_price,
       oi.quantity * oi.unit_price AS revenue,
       oi.quantity * p.unit_cost   AS cost,
       oi.quantity * (oi.unit_price - p.unit_cost) AS profit
FROM order_items oi
JOIN orders    o ON o.order_id    = oi.order_id
JOIN customers c ON c.customer_id = o.customer_id
JOIN products  p ON p.product_id  = oi.product_id;

-- One row per order (use for order counts, open orders, recent orders)
CREATE OR REPLACE VIEW vw_orders AS
SELECT o.order_id, o.order_date, o.status,
       c.customer_id, c.full_name AS customer_name, c.city,
       (SELECT p2.product_name
          FROM order_items i2 JOIN products p2 ON p2.product_id = i2.product_id
         WHERE i2.order_id = o.order_id
         ORDER BY i2.order_item_id LIMIT 1)        AS main_product,
       SUM(oi.quantity)                            AS units,
       SUM(oi.quantity * oi.unit_price)            AS order_total
FROM orders o
JOIN customers   c  ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
GROUP BY o.order_id, o.order_date, o.status, c.customer_id, c.full_name, c.city;

/* ===================== KPI CARDS ===================== */

-- 1. Total Sales (+ growth vs previous 30 days)
SELECT ROUND(sales_cur, 2)  AS total_sales,
       ROUND(sales_prev, 2) AS previous_sales,
       ROUND((sales_cur / sales_prev - 1) * 100, 1) AS growth_pct
FROM (
  SELECT
    SUM(CASE WHEN order_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of
             THEN revenue END) AS sales_cur,
    SUM(CASE WHEN order_date BETWEEN DATE_SUB(@as_of, INTERVAL 59 DAY) AND DATE_SUB(@as_of, INTERVAL 30 DAY)
             THEN revenue END) AS sales_prev
  FROM vw_sales_fact
  WHERE status <> 'Cancelled'
) t;

-- 2. New Customers (+ growth)
SELECT cur AS new_customers, prev AS previous_new_customers,
       ROUND((cur / prev - 1) * 100, 1) AS growth_pct
FROM (
  SELECT
    SUM(signup_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of) AS cur,
    SUM(signup_date BETWEEN DATE_SUB(@as_of, INTERVAL 59 DAY) AND DATE_SUB(@as_of, INTERVAL 30 DAY)) AS prev
  FROM customers
) t;

-- 3. Open Orders
SELECT COUNT(*) AS open_orders
FROM orders
WHERE status IN ('Processing','Paid','Shipped');

-- 4. Conversion Rate = orders / website sessions (last 30 days)
SELECT ROUND(100 * o.orders_cnt / s.sessions_cnt, 2) AS conversion_rate_pct
FROM (SELECT COUNT(*) AS orders_cnt FROM orders
       WHERE status <> 'Cancelled'
         AND order_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of) o
CROSS JOIN
     (SELECT SUM(sessions) AS sessions_cnt FROM web_sessions
       WHERE session_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of) s;

/* ===================== BEST-SELLING PRODUCTS (Top 5) ===================== */
SELECT product_name,
       MAX(unit_price)  AS price,
       SUM(quantity)    AS units_sold,
       SUM(revenue)     AS revenue
FROM vw_sales_fact
WHERE status <> 'Cancelled'
  AND order_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of
GROUP BY product_id, product_name
ORDER BY units_sold DESC, revenue DESC
LIMIT 5;

/* ===================== ORDER OVERVIEW ===================== */

-- Weekly trend: 12 rolling 7-day buckets ending @as_of
SELECT FLOOR(DATEDIFF(order_date, DATE_SUB(@as_of, INTERVAL 83 DAY)) / 7) + 1 AS week_no,
       MIN(order_date) AS first_order_day,
       ROUND(SUM(revenue), 2) AS sales
FROM vw_sales_fact
WHERE status <> 'Cancelled'
  AND order_date BETWEEN DATE_SUB(@as_of, INTERVAL 83 DAY) AND @as_of
GROUP BY week_no
ORDER BY week_no;

-- Sales by weekday (Mon-Sun) for the last 30 days
SELECT DAYNAME(order_date) AS weekday, WEEKDAY(order_date) AS day_no,
       ROUND(SUM(revenue), 2) AS sales
FROM vw_sales_fact
WHERE status <> 'Cancelled'
  AND order_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of
GROUP BY weekday, day_no
ORDER BY day_no;

-- Recent Orders (latest 5)
SELECT order_id, customer_name, main_product, order_total, status
FROM vw_orders
ORDER BY order_date DESC, order_id DESC
LIMIT 5;

-- Order status mix
SELECT status, COUNT(*) AS orders FROM orders GROUP BY status ORDER BY orders DESC;

/* ===================== CUSTOMER INSIGHTS ===================== */

-- Retention rate = customers with 2+ orders / customers with 1+ orders
SELECT COUNT(*) AS customers_with_orders,
       SUM(n >= 2) AS repeat_customers,
       ROUND(100 * SUM(n >= 2) / COUNT(*), 1) AS retention_rate_pct
FROM (SELECT customer_id, COUNT(*) AS n
        FROM orders WHERE status <> 'Cancelled'
       GROUP BY customer_id) t;

-- Customer segments by number of orders
SELECT CASE WHEN n = 1 THEN 'New (1 order)'
            WHEN n <= 3 THEN 'Returning (2-3)'
            ELSE 'Loyal (4+)' END AS segment,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM (SELECT customer_id, COUNT(*) AS n
        FROM orders WHERE status <> 'Cancelled'
       GROUP BY customer_id) t
GROUP BY segment
ORDER BY MIN(n);

-- Top locations by sales (last 30 days)
SELECT city, ROUND(SUM(revenue), 2) AS sales
FROM vw_sales_fact
WHERE status <> 'Cancelled'
  AND order_date BETWEEN DATE_SUB(@as_of, INTERVAL 29 DAY) AND @as_of
GROUP BY city
ORDER BY sales DESC
LIMIT 3;

/* ===================== INVENTORY SNAPSHOT ===================== */

-- Low-stock alerts (stock at or below the reorder level)
SELECT product_name, category, stock_qty, reorder_level,
       reorder_level - stock_qty AS units_short
FROM products
WHERE stock_qty <= reorder_level
ORDER BY units_short DESC;

SELECT COUNT(*) AS low_stock_items FROM products WHERE stock_qty <= reorder_level;

/* ===================== EXTRA ANALYSIS ===================== */

-- Monthly sales, profit and orders
SELECT DATE_FORMAT(order_date, '%Y-%m') AS month,
       ROUND(SUM(revenue), 2) AS sales,
       ROUND(SUM(profit), 2)  AS profit,
       COUNT(DISTINCT order_id) AS orders
FROM vw_sales_fact
WHERE status <> 'Cancelled'
GROUP BY month
ORDER BY month;

-- Sales and margin by category
SELECT category, ROUND(SUM(revenue), 2) AS sales,
       ROUND(100 * SUM(profit) / SUM(revenue), 1) AS margin_pct
FROM vw_sales_fact
WHERE status <> 'Cancelled'
GROUP BY category
ORDER BY sales DESC;

-- Top 10 customers by lifetime spend
SELECT customer_name, city, COUNT(DISTINCT order_id) AS orders, ROUND(SUM(revenue), 2) AS lifetime_sales
FROM vw_sales_fact
WHERE status <> 'Cancelled'
GROUP BY customer_id, customer_name, city
ORDER BY lifetime_sales DESC
LIMIT 10;
