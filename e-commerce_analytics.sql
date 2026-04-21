-- =========================================
-- E-COMMERCE ANALYTICS PROJECT (SQL)
-- =========================================

CREATE DATABASE e_commerce_company;
USE e_commerce_company;

-- ================================
-- 1. DATA EXPLORATION
-- ================================

-- Q Describe tables structure
DESC Customers;
DESC Products;
DESC Orders;
DESC OrderDetails;


-- ================================
-- 2. CUSTOMER & MARKET ANALYSIS
-- ================================

-- Q Identify top 3 cities with highest customer concentration
SELECT location,
COUNT(customer_id) AS number_of_customers
FROM customers
GROUP BY location
ORDER BY number_of_customers DESC
LIMIT 3;


-- Q Segment customers based on order frequency
WITH cte AS (
    SELECT customer_id,
    COUNT(order_id) AS number_of_orders
    FROM orders
    GROUP BY customer_id
),
cte1 AS (
    SELECT number_of_orders,
    COUNT(customer_id) AS customer_count
    FROM cte
    GROUP BY number_of_orders
)
SELECT 
CASE
    WHEN number_of_orders = 1 THEN 'One-time Buyers'
    WHEN number_of_orders BETWEEN 2 AND 4 THEN 'Occasional'
    ELSE 'Regular Customers'
END AS customer_segment,
SUM(customer_count) AS total_customers
FROM cte1
GROUP BY customer_segment;


-- Q Analyze customer acquisition trends
WITH info AS (
    SELECT customer_id,
    MIN(DATE_FORMAT(order_date,'%Y-%m')) AS first_purchase_month
    FROM orders
    GROUP BY customer_id
)
SELECT first_purchase_month,
COUNT(customer_id) AS total_new_customers
FROM info
GROUP BY first_purchase_month;


-- ================================
-- 3. SALES & REVENUE ANALYSIS
-- ================================

-- Q Calculate month-over-month sales growth
WITH sales AS (
    SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,
    SUM(total_amount) AS total_sales
    FROM orders
    GROUP BY month
),
prev AS (
    SELECT month,
    total_sales,
    LAG(total_sales) OVER(ORDER BY month) AS prev_sales
    FROM sales
)
SELECT month,
total_sales,
ROUND(((total_sales - prev_sales)/prev_sales)*100,2) AS percent_change
FROM prev;


-- Q Analyze month-over-month average order value changes
WITH sales AS (
    SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,
    ROUND(AVG(total_amount),2) AS avg_order_value
    FROM orders
    GROUP BY month
),
prev AS (
    SELECT month,
    avg_order_value,
    LAG(avg_order_value) OVER(ORDER BY month) AS prev_value
    FROM sales
)
SELECT month,
avg_order_value,
(avg_order_value - prev_value) AS change_in_value
FROM prev;


-- Q Identify peak sales periods
SELECT DATE_FORMAT(order_date,'%Y-%m') AS month,
SUM(total_amount) AS total_sales
FROM orders
GROUP BY month
ORDER BY total_sales DESC
LIMIT 3;


-- ================================
-- 4. PRODUCT & INVENTORY ANALYSIS
-- ================================

-- Q Identify high-revenue products with low average quantity
SELECT product_id,
AVG(quantity) AS avg_quantity,
SUM(quantity * price_per_unit) AS total_revenue
FROM orderdetails
GROUP BY product_id
HAVING avg_quantity = 2
ORDER BY total_revenue DESC;


-- Q Analyze category-wise customer reach
SELECT p.category,
COUNT(DISTINCT o.customer_id) AS unique_customers
FROM products p
JOIN orderdetails od ON p.product_id = od.product_id
JOIN orders o ON o.order_id = od.order_id
GROUP BY p.category
ORDER BY unique_customers DESC;


-- Q Identify high-demand products based on sales frequency
SELECT product_id,
COUNT(order_id) AS sales_frequency,
SUM(quantity) AS total_quantity
FROM orderdetails
GROUP BY product_id
ORDER BY sales_frequency DESC
LIMIT 5;


-- Q Detect low-engagement products
WITH info AS (
    SELECT p.product_id,
    p.name,
    COUNT(DISTINCT c.customer_id) AS unique_customer_count
    FROM products p
    JOIN orderdetails od ON p.product_id = od.product_id
    JOIN orders o ON od.order_id = o.order_id
    JOIN customers c ON c.customer_id = o.customer_id
    GROUP BY p.product_id, p.name
)
SELECT *
FROM info
WHERE unique_customer_count < (
    SELECT 0.4 * COUNT(customer_id) FROM customers
);
