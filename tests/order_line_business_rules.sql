-- Bad line math corrupts gross sales. Lost or multiplied lines break source reconciliation.
-- This test keeps quantity-99 records but requires them to be flagged.
with fact as (select * from {{ ref('fct_order_lines') }}),
source_count as (select count(*) as n from {{ ref('stg_orders') }})
select order_line_key as issue_key
from fact
where quantity is null or quantity <= 0 or unit_price is null or gross_amount is null
   or gross_amount <> unit_price * quantity
   or quantity_review_flag is distinct from (quantity = 99)
union all
select 'source_row_count_mismatch'
from source_count
where n <> (select count(*) from fact)
