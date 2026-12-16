-- Q1. Which restaurants ranked highest in delivered gross sales in each cuisine in 2024?
with totals as (
    select r.cuisine, r.restaurant_name, r.restaurant_key,
           sum(f.gross_amount) as gross_sales,
           sum(case when f.quantity_review_flag then 0 else f.gross_amount end) as gross_without_flags
    from fct_order_lines f
    join dim_restaurant r using (restaurant_key)
    join dim_date d using (date_key)
    where d.calendar_year = 2024 and f.order_status = 'delivered'
    group by r.cuisine, r.restaurant_name, r.restaurant_key
)
select cuisine, restaurant_name, gross_sales, gross_without_flags,
       dense_rank() over (partition by cuisine order by gross_sales desc) as cuisine_rank
from totals
order by cuisine, cuisine_rank, restaurant_key;

-- Q2. How did delivered gross sales change month to month, and what was the 2024 YTD total?
with monthly as (
    select d.month_number, min(d.month_name) as month_name,
           coalesce(sum(f.gross_amount), 0) as monthly_gross
    from dim_date d
    left join fct_order_lines f on d.date_key = f.date_key and f.order_status = 'delivered'
    where d.calendar_year = 2024
    group by d.month_number
)
select month_number, month_name, monthly_gross,
       sum(monthly_gross) over (order by month_number rows unbounded preceding) as ytd_gross,
       lag(monthly_gross) over (order by month_number) as previous_month,
       monthly_gross - lag(monthly_gross) over (order by month_number) as month_change
from monthly
order by month_number;

-- Q3. Which three menu items per category led sales after excluding quantity-99 lines?
with totals as (
    select i.item_category, i.item_id, i.item_name, sum(f.gross_amount) as gross_sales
    from fct_order_lines f join dim_menu_item i using (item_key)
    join dim_date d using (date_key)
    where d.calendar_year = 2024 and f.order_status = 'delivered'
      and not f.quantity_review_flag
    group by i.item_category, i.item_id, i.item_name
),
ranked as (
    select *, row_number() over (
        partition by item_category order by gross_sales desc, item_id
    ) as item_rank,
    sum(gross_sales) over (partition by item_category) as category_gross,
    lead(gross_sales) over (
        partition by item_category order by gross_sales desc, item_id
    ) as next_item_gross
    from totals
)
select item_category, item_id, item_name, gross_sales, item_rank,
       round(100.0 * gross_sales / nullif(category_gross, 0), 2) as category_share_pct,
       gross_sales - next_item_gross as lead_over_next_item
from ranked
where item_rank <= 3
order by item_category, item_rank;
