set search_path = shop, public;

-- Foreign keys are not indexed automatically in Postgres.
create index idx_orders_customer     on orders (customer_id, ordered_at desc);
create index idx_order_items_product on order_items (product_id);
create index idx_products_category   on products (category_id);
create index idx_payments_order      on payments (order_id);

-- Most reports only look at orders that actually earned money.
create index idx_orders_revenue_date on orders (ordered_at)
    where status in ('paid', 'shipped', 'delivered');
