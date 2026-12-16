-- MetroEats | Nine business queries for calendar 2024.
-- Gross sales are delivered line totals before any discount adjustment.
-- NULL discounts and tips stay unknown. Monetary figures are not profit.

-- Q01. Which cuisines generated the most delivered gross sales each month?
SELECT DATE_TRUNC(o.order_day, MONTH) AS order_month,
       COALESCE(r.cuisine, 'unknown') AS cuisine,
       ROUND(SUM(l.line_total), 2) AS gross_sales
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l ON o.order_id = l.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS r ON o.restaurant_id = r.restaurant_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY order_month, cuisine
ORDER BY order_month, gross_sales DESC, cuisine;

-- Q02. Which restaurants with at least 25 delivered orders led gross sales?
SELECT o.restaurant_id, COALESCE(r.restaurant_name, 'Unknown') AS restaurant_name,
       COUNT(DISTINCT o.order_id) AS delivered_orders,
       ROUND(SUM(l.line_total), 2) AS gross_sales,
       ROUND(SUM(l.line_total) / COUNT(DISTINCT o.order_id), 2) AS gross_per_order
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l ON o.order_id = l.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS r ON o.restaurant_id = r.restaurant_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY o.restaurant_id, restaurant_name
HAVING COUNT(DISTINCT o.order_id) >= 25
ORDER BY gross_sales DESC, o.restaurant_id
LIMIT 10;

-- Q03. Which menu categories are most sensitive to quantity-99 lines?
-- The sensitivity case is not a data correction. Other lines remain intact.
SELECT COALESCE(m.item_category, 'unknown') AS item_category,
       SUM(CASE WHEN l.quantity = 99 THEN 1 ELSE 0 END) AS flagged_lines,
       ROUND(SUM(l.line_total), 2) AS observed_gross_sales,
       ROUND(SUM(CASE WHEN l.quantity <> 99 THEN l.line_total ELSE 0 END), 2) AS gross_without_flagged_lines,
       ROUND(100.0 * SUM(CASE WHEN l.quantity = 99 THEN l.line_total ELSE 0 END)
             / NULLIF(SUM(l.line_total), 0), 2) AS flagged_sales_pct
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o ON l.order_id = o.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_menu_items` AS m ON l.item_id = m.item_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY item_category
ORDER BY flagged_sales_pct DESC, item_category;

-- Q04. Which cities had the highest repeat share among delivered customers?
WITH customer_orders AS (
    SELECT o.customer_id, COALESCE(c.customer_city, 'Unknown') AS city,
           COUNT(*) AS delivered_orders
    FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
    LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers` AS c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
    GROUP BY o.customer_id, city
)
SELECT city, COUNT(*) AS active_customers,
       SUM(CASE WHEN delivered_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN delivered_orders >= 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM customer_orders
GROUP BY city
HAVING COUNT(*) >= 10
ORDER BY repeat_pct DESC, active_customers DESC, city;

-- Q05. Which payment methods carried the most delivered orders and gross sales?
WITH order_sales AS (
    SELECT order_id, SUM(line_total) AS gross_sales
    FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines`
    GROUP BY order_id
)
SELECT COALESCE(NULLIF(o.payment_method, ''), 'unknown') AS payment_method,
       COUNT(*) AS delivered_orders,
       ROUND(SUM(s.gross_sales), 2) AS gross_sales,
       ROUND(AVG(s.gross_sales), 2) AS gross_per_order
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
JOIN order_sales AS s ON o.order_id = s.order_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY payment_method
ORDER BY delivered_orders DESC, payment_method;

-- Q06. Which vehicle types had the highest cancellation share among assigned orders?
SELECT COALESCE(d.vehicle_type, 'unknown') AS vehicle_type,
       COUNT(*) AS assigned_orders,
       SUM(CASE WHEN o.order_status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders,
       ROUND(100.0 * SUM(CASE WHEN o.order_status = 'cancelled' THEN 1 ELSE 0 END) / COUNT(*), 2) AS cancellation_pct
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_drivers` AS d ON o.driver_id = d.driver_id
WHERE o.driver_id IS NOT NULL
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY vehicle_type
HAVING COUNT(*) >= 25
ORDER BY cancellation_pct DESC, assigned_orders DESC, vehicle_type;

-- Q07. At which restaurants is missing discount data most material?
-- A missing discount is unknown, not zero. Report gross sales on those lines.
SELECT o.restaurant_id, COALESCE(r.restaurant_name, 'Unknown') AS restaurant_name,
       COUNT(*) AS delivered_lines,
       SUM(CASE WHEN l.discount IS NULL THEN 1 ELSE 0 END) AS missing_discount_lines,
       ROUND(100.0 * SUM(CASE WHEN l.discount IS NULL THEN 1 ELSE 0 END) / COUNT(*), 2) AS missing_discount_pct,
       ROUND(SUM(CASE WHEN l.discount IS NULL THEN l.line_total ELSE 0 END), 2) AS gross_with_unknown_discount
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l ON o.order_id = l.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS r ON o.restaurant_id = r.restaurant_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY o.restaurant_id, restaurant_name
HAVING COUNT(*) >= 25
ORDER BY gross_with_unknown_discount DESC, missing_discount_pct DESC, o.restaurant_id
LIMIT 10;

-- Q08. How does tip coverage differ across customer cities?
-- Tip is counted once per order, and its mean is over known tips only.
SELECT COALESCE(c.customer_city, 'Unknown') AS city,
       COUNT(*) AS delivered_orders,
       COUNT(o.tip) AS orders_with_known_tip,
       COUNT(*) - COUNT(o.tip) AS orders_with_unknown_tip,
       ROUND(100.0 * COUNT(o.tip) / COUNT(*), 2) AS tip_coverage_pct,
       ROUND(AVG(o.tip), 2) AS avg_known_tip
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers` AS c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY city
HAVING COUNT(*) >= 25
ORDER BY tip_coverage_pct, city;

-- Q09. Which repeat customers contributed the most gross sales for retention outreach?
WITH customer_sales AS (
    SELECT o.customer_id, COUNT(DISTINCT o.order_id) AS delivered_orders,
           ROUND(SUM(l.line_total), 2) AS gross_sales
    FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
    JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l ON o.order_id = l.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
    GROUP BY o.customer_id
    HAVING COUNT(DISTINCT o.order_id) >= 3
)
SELECT s.customer_id, COALESCE(c.loyalty_tier, 'unknown') AS loyalty_tier,
       s.delivered_orders, s.gross_sales
FROM customer_sales AS s
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers` AS c ON s.customer_id = c.customer_id
ORDER BY gross_sales DESC, s.customer_id
LIMIT 10;
