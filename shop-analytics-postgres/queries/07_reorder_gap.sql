-- How long customers wait between orders, by city.
set search_path = shop, public;

with gaps as (
    select o.customer_id,
           c.city,
           o.ordered_at - lag(o.ordered_at) over (partition by o.customer_id order by o.ordered_at) as gap
    from orders o
    join customers c using (customer_id)
    where o.status in ('paid', 'shipped', 'delivered')
)
select city,
       count(gap)                                                       as repeat_orders,
       round(avg(extract(epoch from gap) / 86400)::numeric, 1)          as avg_days_between,
       round((extract(epoch from percentile_cont(0.5) within group (order by gap)) / 86400)::numeric, 1) as median_days
from gaps
where gap is not null
group by city
order by avg_days_between;
