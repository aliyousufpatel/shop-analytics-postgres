-- Products that will run out within 14 days at the last-30-day sales rate.
set search_path = shop, public;

with velocity as (
    select oi.product_id,
           sum(oi.quantity) / 30.0 as units_per_day
    from order_items oi
    join orders o using (order_id)
    where o.ordered_at >= now() - interval '30 days'
      and o.status not in ('cancelled', 'refunded')
    group by 1
)
select p.sku,
       p.name,
       p.stock,
       round(v.units_per_day, 2)              as units_per_day,
       round(p.stock / v.units_per_day, 1)    as days_of_cover
from products p
join velocity v using (product_id)
where p.is_active
  and p.stock / v.units_per_day < 14
order by days_of_cover;
