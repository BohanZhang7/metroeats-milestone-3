-- MetroEats Milestone 2 | Setup in the existing BigQuery dataset
-- Run the whole script. Only m2_ tables are created or refreshed.

-- Show actual imported row counts before doing any transformation.
SELECT 'fp_customers' AS table_name, COUNT(*) AS row_count FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_customers`
UNION ALL SELECT 'fp_drivers', COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_drivers`
UNION ALL SELECT 'fp_menu_items', COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_menu_items`
UNION ALL SELECT 'fp_orders', COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_orders`
UNION ALL SELECT 'fp_restaurants', COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_restaurants`
ORDER BY table_name;

ASSERT (
    (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_customers`) = 200
    AND (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_drivers`) = 30
    AND (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_menu_items`) = 150
    AND (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_orders`) = 5011
    AND (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_restaurants`) = 42
) AS 'The uploaded table counts do not match the Milestone 1 source files';

-- Keep a faithful typed staging copy. Preserve blank discounts and tips as NULL.
CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_source_lines` AS
SELECT
    CAST(order_id AS INT64) AS order_id,
    CAST(order_datetime AS TIMESTAMP) AS order_datetime,
    DATE(CAST(order_datetime AS TIMESTAMP)) AS order_day,
    CAST(customer_id AS INT64) AS customer_id,
    CAST(restaurant_id AS INT64) AS restaurant_id,
    CAST(driver_id AS INT64) AS driver_id,
    CAST(item_id AS INT64) AS item_id,
    CAST(unit_price AS NUMERIC) AS unit_price,
    CAST(quantity AS INT64) AS quantity,
    CAST(line_total AS NUMERIC) AS line_total,
    CAST(NULLIF(TRIM(CAST(discount AS STRING)), '') AS NUMERIC) AS discount,
    CAST(NULLIF(TRIM(CAST(tip AS STRING)), '') AS NUMERIC) AS tip,
    LOWER(TRIM(payment_method)) AS payment_method,
    LOWER(TRIM(order_status)) AS order_status
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_orders`;

-- As in M1, order headers must agree within order_id. DISTINCT must not
-- silently produce multiple header rows for one order.
ASSERT (
    SELECT COUNT(*) = 2600 AND COUNT(DISTINCT order_id) = 2600
    FROM (
        SELECT DISTINCT order_id, order_datetime, customer_id, restaurant_id,
               driver_id, tip, payment_method, order_status
        FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_source_lines`
    ) AS headers
) AS 'The order header grain is not one row per order';

CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers` AS
SELECT CAST(customer_id AS INT64) AS customer_id,
       NULLIF(TRIM(city), '') AS customer_city,
       NULLIF(TRIM(state), '') AS customer_state,
       NULLIF(LOWER(TRIM(loyalty_tier)), '') AS loyalty_tier
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_customers`;

CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS
SELECT CAST(restaurant_id AS INT64) AS restaurant_id,
       NULLIF(TRIM(restaurant_name), '') AS restaurant_name,
       NULLIF(LOWER(TRIM(cuisine)), '') AS cuisine
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_restaurants`;

CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_drivers` AS
SELECT CAST(driver_id AS INT64) AS driver_id,
       NULLIF(LOWER(TRIM(vehicle_type)), '') AS vehicle_type
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_drivers`;

CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_menu_items` AS
SELECT CAST(item_id AS INT64) AS item_id,
       NULLIF(TRIM(item_name), '') AS item_name,
       NULLIF(LOWER(TRIM(item_category)), '') AS item_category
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.fp_menu_items`;

ASSERT (
    (SELECT COUNT(*) = COUNT(DISTINCT customer_id) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers`)
    AND (SELECT COUNT(*) = COUNT(DISTINCT restaurant_id) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants`)
    AND (SELECT COUNT(*) = COUNT(DISTINCT driver_id) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_drivers`)
    AND (SELECT COUNT(*) = COUNT(DISTINCT item_id) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_menu_items`)
) AS 'A reference table contains a duplicate or missing key';

CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS
SELECT DISTINCT order_id, order_datetime, order_day, customer_id, restaurant_id,
       driver_id, tip, payment_method, order_status
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_source_lines`;

-- Keep all source lines as in M1. Exact duplicate inputs get distinct
-- synthetic line numbers. The sequence is not a persistent source key.
CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS
SELECT order_id,
       ROW_NUMBER() OVER (
           PARTITION BY order_id
           ORDER BY item_id, unit_price, quantity, line_total, discount
       ) AS line_no,
       item_id, unit_price, quantity, line_total, discount
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_source_lines`;

-- Same curated records and definitions in both comparison schemas.
-- Tip intentionally stays off the flat line table to avoid double counting.
CREATE OR REPLACE TABLE `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_line_flat` AS
SELECT l.order_id, l.line_no, l.item_id, l.quantity, l.unit_price,
       l.line_total, l.discount, o.order_day, o.customer_id, o.restaurant_id,
       o.driver_id, o.payment_method, o.order_status,
       c.customer_city, c.customer_state, c.loyalty_tier,
       r.restaurant_name, r.cuisine, d.vehicle_type, m.item_name, m.item_category
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines` AS l
JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders` AS o ON l.order_id = o.order_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_customers` AS c ON o.customer_id = c.customer_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_restaurants` AS r ON o.restaurant_id = r.restaurant_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_drivers` AS d ON o.driver_id = d.driver_id
LEFT JOIN `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_menu_items` AS m ON l.item_id = m.item_id;

-- Capture this final result for the warehouse verification evidence.
SELECT
    (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_orders`) AS order_headers,
    (SELECT COUNT(*) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_lines`) AS normalized_lines,
    COUNT(*) AS flat_lines,
    COUNT(DISTINCT order_id) AS flat_distinct_orders,
    SUM(line_total) AS flat_gross_all_statuses,
    SUM(line_total) - (SELECT SUM(line_total) FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_source_lines`) AS gross_difference
FROM `project-f7d11e80-f29a-48f2-a42.ALY6600.m2_order_line_flat`;
