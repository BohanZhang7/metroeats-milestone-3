-- Use only versions observed by the warehouse as of the order timestamp.
-- The historic extract predates the first snapshot, so its customer version is Unknown.
select
    'orders_extract_v1:' || l.source_row as order_line_key,
    l.order_id, l.source_row, l.customer_id as source_customer_id,
    l.order_datetime, d.date_key, r.restaurant_key, i.item_key,
    coalesce(c.customer_key, 'customer:unknown') as customer_key,
    l.payment_method, l.order_status,
    l.unit_price, l.quantity, l.gross_amount, l.source_discount, l.quantity_review_flag
from {{ ref('int_order_lines') }} as l
left join {{ ref('dim_date') }} as d on l.order_date = d.calendar_date
left join {{ ref('dim_restaurant') }} as r on l.restaurant_id = r.restaurant_id
left join {{ ref('dim_menu_item') }} as i on l.item_id = i.item_id
left join {{ ref('dim_customer') }} as c
    on l.customer_id = c.customer_id
    and l.order_datetime >= c.effective_at
    and (l.order_datetime < c.expiration_at or c.expiration_at is null)
