-- Monthly cohorts: share of customers who ordered again N months after
-- their first order.
set search_path = shop, public;

with valid as (
    select customer_id, date_trunc('month', ordered_at)::date as order_month
    from orders
    where status in ('paid', 'shipped', 'delivered')
),
cohort as (
    select customer_id, min(order_month) as cohort_month
    from valid group by 1
),
activity as (
    select c.cohort_month,
           (extract(year from age(v.order_month, c.cohort_month)) * 12
            + extract(month from age(v.order_month, c.cohort_month)))::int as month_n,
           count(distinct v.customer_id) as active
    from valid v
    join cohort c using (customer_id)
    group by 1, 2
)
select cohort_month,
       max(active) filter (where month_n = 0)  as size,
       round(100.0 * max(active) filter (where month_n = 1) / max(active) filter (where month_n = 0), 1) as m1_pct,
       round(100.0 * max(active) filter (where month_n = 3) / max(active) filter (where month_n = 0), 1) as m3_pct,
       round(100.0 * max(active) filter (where month_n = 6) / max(active) filter (where month_n = 0), 1) as m6_pct
from activity
group by cohort_month
order by cohort_month;
