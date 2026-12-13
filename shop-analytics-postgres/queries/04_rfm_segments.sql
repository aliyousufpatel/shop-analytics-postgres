-- RFM scoring: recency, frequency, monetary, each split into quintiles.
set search_path = shop, public;

with base as (
    select customer_id,
           current_date - max(ordered_at)::date as recency_days,
           count(*)                             as frequency,
           sum(total_amount)                    as monetary
    from orders
    where status in ('paid', 'shipped', 'delivered')
    group by 1
),
scored as (
    select *,
           ntile(5) over (order by recency_days desc) as r,
           ntile(5) over (order by frequency)         as f,
           ntile(5) over (order by monetary)          as m
    from base
)
select case
           when r >= 4 and f >= 4 then 'Champions'
           when r >= 3 and f >= 3 then 'Loyal'
           when r >= 4 and f <= 2 then 'New / promising'
           when r <= 2 and f >= 3 then 'At risk'
           when r <= 2 and f <= 2 then 'Lost'
           else 'Needs attention'
       end as segment,
       count(*)                        as customers,
       round(avg(monetary), 2)         as avg_spend,
       round(avg(recency_days))        as avg_days_since_order
from scored
group by 1
order by customers desc;
