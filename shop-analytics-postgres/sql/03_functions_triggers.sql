set search_path = shop, public;

-- 1. Fill in the price snapshot when the caller does not supply one.
create function fn_item_price() returns trigger
language plpgsql as $$
begin
    if new.unit_price is null then
        select unit_price into new.unit_price
        from products where product_id = new.product_id;
    end if;
    return new;
end $$;

create trigger trg_item_price
    before insert on order_items
    for each row execute function fn_item_price();

-- 2. Take stock when an item is added. The CHECK on products.stock
--    rejects the insert if there is not enough.
create function fn_item_stock() returns trigger
language plpgsql as $$
begin
    update products set stock = stock - new.quantity
    where product_id = new.product_id;
    return null;
end $$;

create trigger trg_item_stock
    after insert on order_items
    for each row execute function fn_item_stock();

-- 3. Keep orders.total_amount equal to the sum of its items.
create function fn_order_total() returns trigger
language plpgsql as $$
declare
    target bigint := coalesce(new.order_id, old.order_id);
begin
    update orders o
    set total_amount = coalesce((
        select sum(quantity * unit_price)
        from order_items where order_id = target), 0)
    where o.order_id = target;
    return null;
end $$;

create trigger trg_order_total
    after insert or update or delete on order_items
    for each row execute function fn_order_total();

-- 4. Put stock back when an order is cancelled.
create function fn_restock_on_cancel() returns trigger
language plpgsql as $$
begin
    if new.status = 'cancelled' and old.status <> 'cancelled' then
        update products p
        set stock = p.stock + oi.quantity
        from order_items oi
        where oi.order_id = new.order_id
          and oi.product_id = p.product_id;
    end if;
    return null;
end $$;

create trigger trg_restock_on_cancel
    after update of status on orders
    for each row execute function fn_restock_on_cancel();

-- Place an order in one call:
--   select shop.place_order(1, '[{"product_id": 5, "quantity": 2}]');
create function place_order(p_customer bigint, p_items jsonb)
returns bigint
language plpgsql as $$
declare
    v_order bigint;
begin
    if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
        raise exception 'p_items must be a non-empty JSON array';
    end if;

    insert into orders (customer_id) values (p_customer)
    returning order_id into v_order;

    insert into order_items (order_id, product_id, quantity)
    select v_order, (i ->> 'product_id')::bigint, (i ->> 'quantity')::int
    from jsonb_array_elements(p_items) as i;

    return v_order;
end $$;

create procedure cancel_order(p_order bigint)
language plpgsql as $$
begin
    update orders set status = 'cancelled'
    where order_id = p_order and status in ('pending', 'paid');

    if not found then
        raise exception 'order % does not exist or can no longer be cancelled', p_order;
    end if;
end $$;
