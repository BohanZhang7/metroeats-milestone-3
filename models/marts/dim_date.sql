select
    cast(strftime(calendar_date, '%Y%m%d') as integer) as date_key,
    cast(calendar_date as date) as calendar_date,
    extract(year from calendar_date)::integer as calendar_year,
    extract(quarter from calendar_date)::integer as quarter_number,
    extract(month from calendar_date)::integer as month_number,
    strftime(calendar_date, '%B') as month_name,
    strftime(calendar_date, '%A') as weekday_name,
    extract(isodow from calendar_date) in (6, 7) as is_weekend
from generate_series(date '2024-01-01', date '2025-12-31', interval 1 day) as dates(calendar_date)
