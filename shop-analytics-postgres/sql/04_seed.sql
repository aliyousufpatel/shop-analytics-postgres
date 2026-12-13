-- Reproducible sample data: ~2k Maharashtra customers, 150 products, ~15k orders.
set search_path = shop, public;
select setseed(0.42);

insert into categories (name, parent_id) values
    ('Electronics', null), ('Home', null), ('Fashion', null), ('Books', null);

insert into categories (name, parent_id)
select v.name, p.category_id
from (values
    ('Phones', 'Electronics'), ('Audio', 'Electronics'), ('Laptops', 'Electronics'),
    ('Kitchen', 'Home'), ('Furniture', 'Home'),
    ('Menswear', 'Fashion'), ('Womenswear', 'Fashion'), ('Footwear', 'Fashion'),
    ('Fiction', 'Books'), ('Non-fiction', 'Books')
) as v (name, parent)
join categories p on p.name = v.parent;

insert into customers (email, full_name, city, state, created_at)
select lower(f || '.' || l || g) || '@example.com',
       f || ' ' || l,
       (array['Pune','Mumbai','Nagpur','Nashik','Thane','Aurangabad','Kolhapur','Solapur','Pimpri-Chinchwad','Satara'])[1 + floor(random() * 10)::int],
       'Maharashtra',
       now() - interval '730 days' * power(random(), 1.3)
from (
    select g,
           (array['Aarav','Omkar','Ananya','Sakshi','Rohan','Isha','Shreyas','Mayuri','Pranav','Tejas','Priya','Siddhi'])[1 + floor(random() * 12)::int] as f,
           (array['Patil','Kulkarni','Deshmukh','Jadhav','Pawar','Shinde','More','Gaikwad','Joshi','Bhosale'])[1 + floor(random() * 10)::int] as l
    from generate_series(1, 2000) g
) names;

insert into products (category_id, sku, name, unit_price, stock)
select c.category_id,
       'SKU-' || lpad(g::text, 5, '0'),
       (array['Classic','Compact','Pro','Everyday','Premium','Lite','Smart','Essential'])[1 + floor(random() * 8)::int]
         || ' ' || c.name || ' ' || g,
       round((99 + power(random(), 3) * 24900)::numeric, 2),
       100000
from generate_series(1, 150) g
join lateral (
    select category_id, name from categories
    where parent_id is not null
    order by random() + g * 0 limit 1
) c on true;

-- Orders: a few customers buy a lot, most buy rarely (squared random).
insert into orders (customer_id, status, ordered_at)
select cid,
       (case when r < 0.03 then 'cancelled'
             when r < 0.05 then 'refunded'
             when r < 0.08 then 'pending'
             when r < 0.12 then 'paid'
             when r < 0.18 then 'shipped'
             else 'delivered' end)::order_status,
       c.created_at + (now() - c.created_at) * random()
from (
    select random() as r, 1 + floor(2000 * power(random(), 2))::int as cid
    from generate_series(1, 15000)
) raw
join customers c on c.customer_id = raw.cid;

insert into order_items (order_id, product_id, quantity)
select o.order_id, p.product_id, 1 + floor(random() * 3)::int
from orders o
cross join lateral (
    select product_id from products
    order by random() + o.order_id * 0
    limit 1 + (o.order_id % 4)
) p;

insert into payments (order_id, method, amount, paid_at)
select order_id,
       (array['upi','upi','upi','card','card','netbanking','cod'])[1 + floor(random() * 7)::int],
       total_amount,
       ordered_at + interval '1 minute' * (1 + floor(random() * 90))
from orders
where status not in ('pending', 'cancelled') and total_amount > 0;

-- Replace the 100k placeholder with uneven stock levels so the
-- reorder report has something to find.
update products set stock = floor(power(random(), 2) * 400)::int;

analyze;
