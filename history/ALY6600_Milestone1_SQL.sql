-- ALY6600 Final Project Milestone 1: combined submission SQL
-- Part A profiles the original five tables; Part B builds and verifies the normalized model.
-- In Snowflake, run one statement at a time and follow the P/N labels shown in the PDF.

-- ALY6600 Final Project Milestone 1: Data profiling
-- Source: ALY6600_FINAL.PUBLIC (five imported MetroEats tables).
-- Run one statement at a time in Snowflake. Place each result beside its SQL
-- in the report, organized under the relevant table section.

-- P1. Count order-line rows. ORDERS has one row per order line, not per order.
select count(*) as row_count
from aly6600_final.public.orders;

-- P2. Count distinct orders to establish the order/header grain.
select count(distinct order_id) as distinct_orders
from aly6600_final.public.orders;

-- P3. Count the rows in the four reference tables.
select 'customers' as table_name, count(*) as row_count
from aly6600_final.public.customers
union all
select 'drivers', count(*)
from aly6600_final.public.drivers
union all
select 'menu_items', count(*)
from aly6600_final.public.menu_items
union all
select 'restaurants', count(*)
from aly6600_final.public.restaurants;

-- P4. Inventory the ORDERS columns and their imported Snowflake data types.
select column_name, data_type
from aly6600_final.information_schema.columns
where table_schema = 'PUBLIC'
  and table_name = 'ORDERS'
order by ordinal_position;

-- P5. Inventory columns and types in the four reference tables.
-- Explain the business meaning of each meaningful column in the report.
select table_name, column_name, data_type
from aly6600_final.information_schema.columns
where table_schema = 'PUBLIC'
  and table_name in ('CUSTOMERS', 'DRIVERS', 'MENU_ITEMS', 'RESTAURANTS')
order by table_name, ordinal_position;

-- P6. Profile every imported column: row count, missing count/rate, and
-- distinct nonmissing values. Missing includes SQL NULL and blank text.
-- OBJECT_CONSTRUCT_KEEP_NULL is evaluated in SELECT before FLATTEN.
with row_objects as (
    select 'ORDERS' as table_name, object_construct_keep_null(t.*) as obj
    from aly6600_final.public.orders t
    union all
    select 'CUSTOMERS', object_construct_keep_null(t.*)
    from aly6600_final.public.customers t
    union all
    select 'DRIVERS', object_construct_keep_null(t.*)
    from aly6600_final.public.drivers t
    union all
    select 'MENU_ITEMS', object_construct_keep_null(t.*)
    from aly6600_final.public.menu_items t
    union all
    select 'RESTAURANTS', object_construct_keep_null(t.*)
    from aly6600_final.public.restaurants t
),
cells as (
    select r.table_name, f.key::varchar as column_name, f.value as val
    from row_objects r,
         lateral flatten(input => r.obj) f
),
marked as (
    select table_name, column_name, val,
           iff(is_null_value(val) or trim(val::varchar) = '', 1, 0) as missing
    from cells
)
select table_name, column_name,
       count(*) as total_rows,
       sum(missing) as missing_count,
       round(100.0 * sum(missing) / count(*), 2) as missing_pct,
       count(distinct iff(missing = 1, null, val::varchar)) as distinct_nonmissing
from marked
group by table_name, column_name
order by table_name, column_name;

-- P7. Show the ten most frequent raw values per meaningful categorical
-- column. The 115-row output should be organized by table in the report;
-- it is not intended to fit into one screenshot.
with row_objects as (
    select 'ORDERS' as table_name, object_construct_keep_null(t.*) as obj
    from aly6600_final.public.orders t
    union all
    select 'CUSTOMERS', object_construct_keep_null(t.*)
    from aly6600_final.public.customers t
    union all
    select 'DRIVERS', object_construct_keep_null(t.*)
    from aly6600_final.public.drivers t
    union all
    select 'MENU_ITEMS', object_construct_keep_null(t.*)
    from aly6600_final.public.menu_items t
    union all
    select 'RESTAURANTS', object_construct_keep_null(t.*)
    from aly6600_final.public.restaurants t
),
cells as (
    select r.table_name, f.key::varchar as column_name, f.value as val
    from row_objects r,
         lateral flatten(input => r.obj) f
),
frequency as (
    select table_name, column_name,
           case
               when is_null_value(val) then '[NULL]'
               when trim(val::varchar) = '' then '[BLANK]'
               else val::varchar
           end as raw_value,
           count(*) as value_count
    from cells
    where (table_name = 'ORDERS' and column_name in
           ('CUSTOMER_CITY', 'CUSTOMER_STATE', 'RESTAURANT_CUISINE',
            'ITEM_CATEGORY', 'PAYMENT_METHOD', 'ORDER_STATUS'))
       or (table_name = 'CUSTOMERS' and column_name in
           ('CITY', 'STATE', 'LOYALTY_TIER'))
       or (table_name = 'DRIVERS' and column_name in
           ('VEHICLE_TYPE', 'REGION', 'STATUS'))
       or (table_name = 'MENU_ITEMS' and column_name = 'ITEM_CATEGORY')
       or (table_name = 'RESTAURANTS' and column_name in
           ('CUISINE', 'CITY', 'STATE', 'IS_ACTIVE'))
    group by 1, 2, 3
),
ranked as (
    select *,
           row_number() over (
               partition by table_name, column_name
               order by value_count desc, raw_value
           ) as rank_within_column
    from frequency
)
select table_name, column_name, raw_value, value_count
from ranked
where rank_within_column <= 10
order by table_name, column_name, value_count desc, raw_value;

-- P8. Calculate ranges and averages for measures, not numeric IDs.
-- AVG ignores NULL, so interpret it alongside P6 missing counts.
select 'ORDERS' as table_name, 'UNIT_PRICE' as column_name,
       min(unit_price) as min_value, max(unit_price) as max_value,
       round(avg(unit_price), 2) as avg_value
from aly6600_final.public.orders
union all
select 'ORDERS', 'QUANTITY', min(quantity), max(quantity), round(avg(quantity), 2)
from aly6600_final.public.orders
union all
select 'ORDERS', 'LINE_TOTAL', min(line_total), max(line_total), round(avg(line_total), 2)
from aly6600_final.public.orders
union all
select 'ORDERS', 'DISCOUNT', min(discount), max(discount), round(avg(discount), 2)
from aly6600_final.public.orders
union all
select 'ORDERS', 'TIP', min(tip), max(tip), round(avg(tip), 2)
from aly6600_final.public.orders
union all
select 'MENU_ITEMS', 'BASE_PRICE', min(base_price), max(base_price), round(avg(base_price), 2)
from aly6600_final.public.menu_items
union all
select 'RESTAURANTS', 'COMMISSION_RATE',
       min(commission_rate), max(commission_rate), round(avg(commission_rate), 4)
from aly6600_final.public.restaurants
order by table_name, column_name;

-- P9. Focused quality evidence: capitalization splits logically identical
-- ORDER_STATUS and PAYMENT_METHOD categories into separate raw values.
select 'order_status' as column_name,
       order_status as raw_value,
       count(*) as line_count
from aly6600_final.public.orders
group by order_status
union all
select 'payment_method', payment_method, count(*)
from aly6600_final.public.orders
group by payment_method
order by column_name, raw_value;

-- ALY6600 Final Project Milestone 1: Normalization and verification
-- N1 documents the original inconsistency. N2-N8 build the six-table
-- structure shown in the ERD. N9-N10 verify the populated result.
-- The CREATE TABLE statements have already been run successfully;
-- do not rerun them, because the M1_NORMALIZED tables now exist.
-- PK/FK relationships are shown in the ERD and checked with SQL here;
-- CREATE TABLE AS SELECT does not declare physical PK/FK constraints.

-- N1. Original update-anomaly evidence: customer 5 has two city values
-- on order lines even though CUSTOMERS records Austin.
-- Observed: Austin on 17 lines and Round Rock on 1 line.
-- The discrepancy needs business review; it does not prove which city is wrong.
select o.customer_id,
       c.city as customer_table_city,
       o.customer_city as order_city,
       count(*) as order_lines
from aly6600_final.public.orders o
join aly6600_final.public.customers c
    on o.customer_id = c.customer_id
where o.customer_id = 5
group by o.customer_id, c.city, o.customer_city
order by order_lines desc;

-- N2. Create an isolated schema without modifying the PUBLIC source tables.
create schema if not exists aly6600_final.m1_normalized;

-- N3. Store customer attributes once per customer.
create table aly6600_final.m1_normalized.customers as
select customer_id,
       trim(coalesce(first_name, '') || ' ' || coalesce(last_name, '')) as customer_name,
       email as customer_email,
       city as customer_city,
       zip::varchar as customer_zip,
       state as customer_state
from aly6600_final.public.customers;

-- N4. Store restaurant attributes once per restaurant.
create table aly6600_final.m1_normalized.restaurants as
select restaurant_id,
       restaurant_name,
       cuisine as restaurant_cuisine
from aly6600_final.public.restaurants;

-- N5. Retain the driver identifier referenced by each order.
create table aly6600_final.m1_normalized.drivers as
select driver_id
from aly6600_final.public.drivers;

-- N6. Store item attributes once per item and standardize category case.
create table aly6600_final.m1_normalized.menu_items as
select item_id,
       item_name,
       lower(trim(item_category)) as item_category
from aly6600_final.public.menu_items;

-- N7. Store one header per order. Discount stays on order lines because
-- its value can differ among lines belonging to the same order.
create table aly6600_final.m1_normalized.orders as
select distinct order_id,
       order_datetime,
       customer_id,
       restaurant_id,
       driver_id,
       tip,
       lower(trim(payment_method)) as payment_method,
       lower(trim(order_status)) as order_status
from aly6600_final.public.orders;

-- N8. Preserve one row per source line. The source has no line key, so
-- line_no is generated; (order_id, item_id) is not assumed unique.
-- Indistinguishable duplicate rows receive arbitrary distinct line numbers.
create table aly6600_final.m1_normalized.order_lines as
select order_id,
       row_number() over (
           partition by order_id
           order by item_id, unit_price, quantity, line_total, discount
       ) as line_no,
       item_id,
       unit_price,
       quantity,
       line_total,
       discount
from aly6600_final.public.orders;

-- N9. Verify counts, unique candidate keys, and selected FK relationships.
-- Observed: 5011, 5011, 2600, 2600; all five error counts = 0.
select
    (select count(*) from aly6600_final.public.orders) as source_lines,
    (select count(*) from aly6600_final.m1_normalized.order_lines) as normalized_lines,
    (select count(distinct order_id) from aly6600_final.public.orders) as source_orders,
    (select count(*) from aly6600_final.m1_normalized.orders) as normalized_orders,
    (select count(*) from (
        select order_id from aly6600_final.m1_normalized.orders
        group by order_id having count(*) > 1
    )) as duplicate_order_ids,
    (select count(*) from (
        select order_id, line_no from aly6600_final.m1_normalized.order_lines
        group by order_id, line_no having count(*) > 1
    )) as duplicate_line_keys,
    (select count(*)
     from aly6600_final.m1_normalized.order_lines l
     left join aly6600_final.m1_normalized.orders o on l.order_id = o.order_id
     where o.order_id is null) as orphan_order_lines,
    (select count(*)
     from aly6600_final.m1_normalized.orders o
     left join aly6600_final.m1_normalized.customers c on o.customer_id = c.customer_id
     where c.customer_id is null) as orphan_customers,
    (select count(*)
     from aly6600_final.m1_normalized.order_lines l
     left join aly6600_final.m1_normalized.menu_items m on l.item_id = m.item_id
     where m.item_id is null) as orphan_items;

-- N10. Verify that customer city is stored once in the normalized join.
-- Observed for customer 5: Austin, 18 lines, one joined city value.
-- This removes redundant storage; the original Round Rock exception
-- remains a source-quality question, not proof it was wrong.
select o.customer_id,
       c.customer_city,
       count(*) as order_lines,
       count(distinct c.customer_city) as city_values_in_normalized_join
from aly6600_final.m1_normalized.orders o
join aly6600_final.m1_normalized.order_lines l on o.order_id = l.order_id
join aly6600_final.m1_normalized.customers c on o.customer_id = c.customer_id
where o.customer_id = 5
group by o.customer_id, c.customer_city;

