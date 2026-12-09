-- Overlapping customer versions would multiply lines in an as-of join.
-- More or fewer than one open version makes the next customer update ambiguous.
with versions as (
    select customer_id, effective_at, expiration_at, is_current,
           lead(effective_at) over (partition by customer_id order by effective_at) as next_start,
           count(*) filter (where is_current) over (partition by customer_id) as open_count
    from {{ ref('dim_customer') }}
    where customer_id is not null
)
select * from versions
where open_count <> 1
   or (expiration_at is not null and expiration_at <= effective_at)
   or (next_start is not null and (expiration_at is null or expiration_at > next_start))
