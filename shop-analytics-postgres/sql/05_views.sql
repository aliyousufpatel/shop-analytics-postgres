set search_path = shop, public;

create view v_order_summary as
select o.order_id,
       o.ordered_at,
       o.status,
       c.customer_id,
       c.full_name,
       c.city,
       count(oi.product_id)  as line_count,
       sum(oi.quantity)      as units,
       o.total_amount
from orders o
join customers c using (customer_id)
join order_items oi using (order_id)
group by o.order_id, c.customer_id;

create materialized view mv_monthly_revenue as
select date_trunc('month', ordered_at)::date as month,
       count(*)                              as orders,
       sum(total_amount)                     as revenue,
       round(avg(total_amount), 2)           as avg_order_value
from orders
where status in ('paid', 'shipped', 'delivered')
group by 1;

create unique index on mv_monthly_revenue (month);
-- refresh materialized view concurrently shop.mv_monthly_revenue;
