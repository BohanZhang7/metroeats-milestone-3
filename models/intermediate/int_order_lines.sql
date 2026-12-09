-- CSV record ordinal is stable for this frozen extract only.
select
    source_row, order_id, order_datetime, cast(order_datetime as date) as order_date,
    customer_id, restaurant_id, item_id, payment_method, order_status,
    unit_price, quantity, line_total as gross_amount, discount as source_discount,
    quantity = 99 as quantity_review_flag
from {{ ref('stg_orders') }}
