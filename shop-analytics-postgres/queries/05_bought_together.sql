-- Product pairs that show up in the same order most often, with lift
-- (how much more often than chance).
set search_path = shop, public;

with n as (select count(*)::numeric as total from orders),
pair as (
    select a.product_id as p1, b.product_id as p2, count(*) as together
    from order_items a
    join order_items b on a.order_id = b.order_id and a.product_id < b.product_id
    group by 1, 2
),
single as (
    select product_id, count(*) as cnt from order_items group by 1
)
select p1.name as product_a,
       p2.name as product_b,
       pair.together,
       round((pair.together / n.total) / ((s1.cnt / n.total) * (s2.cnt / n.total)), 2) as lift
from pair
cross join n
join single s1 on s1.product_id = pair.p1
join single s2 on s2.product_id = pair.p2
join products p1 on p1.product_id = pair.p1
join products p2 on p2.product_id = pair.p2
where pair.together >= 5
order by lift desc
limit 15;
