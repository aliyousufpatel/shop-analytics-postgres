-- Top 3 products by revenue inside each top-level category.
set search_path = shop, public;

with sales as (
    select p.product_id,
           p.name,
           coalesce(parent.name, c.name) as category,
           sum(oi.quantity * oi.unit_price) as revenue
    from order_items oi
    join orders o     using (order_id)
    join products p   using (product_id)
    join categories c on c.category_id = p.category_id
    left join categories parent on parent.category_id = c.parent_id
    where o.status in ('paid', 'shipped', 'delivered')
    group by 1, 2, 3
)
select category, rank, name, revenue
from (
    select *, row_number() over (partition by category order by revenue desc) as rank
    from sales
) ranked
where rank <= 3
order by category, rank;
