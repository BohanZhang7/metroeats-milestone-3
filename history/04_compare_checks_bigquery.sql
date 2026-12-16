-- Both difference columns should be zero. Run after 01_setup_bigquery.sql.
WITH c1n AS (
SELECT DATE_TRUNC(o.order_day, MONTH) AS order_month,
       COALESCE(r.cuisine, 'unknown') AS cuisine,
       ROUND(SUM(l.line_total), 2) AS gross_sales
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l ON o.order_id = l.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS r ON o.restaurant_id = r.restaurant_id
WHERE o.order_status = 'delivered'
  AND o.order_day >= DATE '2024-01-01' AND o.order_day < DATE '2025-01-01'
GROUP BY order_month, cuisine
ORDER BY order_month, gross_sales DESC, cuisine
),
c1f AS (
SELECT DATE_TRUNC(order_day, MONTH) AS order_month,
       COALESCE(cuisine, 'unknown') AS cuisine,
       ROUND(SUM(line_total), 2) AS gross_sales
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_line_flat`
WHERE order_status = 'delivered'
  AND order_day >= DATE '2024-01-01' AND order_day < DATE '2025-01-01'
GROUP BY order_month, cuisine
ORDER BY order_month, gross_sales DESC, cuisine
),
c2n AS (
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
ORDER BY repeat_pct DESC, active_customers DESC, city
),
c2f AS (
WITH customer_orders AS (
    SELECT customer_id, COALESCE(customer_city, 'Unknown') AS city,
           COUNT(DISTINCT order_id) AS delivered_orders
    FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_line_flat`
    WHERE order_status = 'delivered'
      AND order_day >= DATE '2024-01-01' AND order_day < DATE '2025-01-01'
    GROUP BY customer_id, city
)
SELECT city, COUNT(*) AS active_customers,
       SUM(CASE WHEN delivered_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN delivered_orders >= 2 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_pct
FROM customer_orders
GROUP BY city
HAVING COUNT(*) >= 10
ORDER BY repeat_pct DESC, active_customers DESC, city
),
c3n AS (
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
ORDER BY cancellation_pct DESC, assigned_orders DESC, vehicle_type
),
c3f AS (
SELECT COALESCE(vehicle_type, 'unknown') AS vehicle_type,
       COUNT(DISTINCT order_id) AS assigned_orders,
       COUNT(DISTINCT CASE WHEN order_status = 'cancelled' THEN order_id END) AS cancelled_orders,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN order_status = 'cancelled' THEN order_id END)
             / COUNT(DISTINCT order_id), 2) AS cancellation_pct
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_line_flat`
WHERE driver_id IS NOT NULL
  AND order_day >= DATE '2024-01-01' AND order_day < DATE '2025-01-01'
GROUP BY vehicle_type
HAVING COUNT(DISTINCT order_id) >= 25
ORDER BY cancellation_pct DESC, assigned_orders DESC, vehicle_type
)
SELECT 'C1' AS comparison_id,
       (SELECT COUNT(*) FROM c1n) AS normalized_rows,
       (SELECT COUNT(*) FROM c1f) AS flat_rows,
       (SELECT COUNT(*) FROM (SELECT * FROM c1n EXCEPT DISTINCT SELECT * FROM c1f)) AS normalized_only,
       (SELECT COUNT(*) FROM (SELECT * FROM c1f EXCEPT DISTINCT SELECT * FROM c1n)) AS flat_only
UNION ALL
SELECT 'C2' AS comparison_id,
       (SELECT COUNT(*) FROM c2n) AS normalized_rows,
       (SELECT COUNT(*) FROM c2f) AS flat_rows,
       (SELECT COUNT(*) FROM (SELECT * FROM c2n EXCEPT DISTINCT SELECT * FROM c2f)) AS normalized_only,
       (SELECT COUNT(*) FROM (SELECT * FROM c2f EXCEPT DISTINCT SELECT * FROM c2n)) AS flat_only
UNION ALL
SELECT 'C3' AS comparison_id,
       (SELECT COUNT(*) FROM c3n) AS normalized_rows,
       (SELECT COUNT(*) FROM c3f) AS flat_rows,
       (SELECT COUNT(*) FROM (SELECT * FROM c3n EXCEPT DISTINCT SELECT * FROM c3f)) AS normalized_only,
       (SELECT COUNT(*) FROM (SELECT * FROM c3f EXCEPT DISTINCT SELECT * FROM c3n)) AS flat_only
ORDER BY comparison_id;
