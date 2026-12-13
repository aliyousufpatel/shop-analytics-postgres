-- Core schema for the shop database.
-- Everything lives in its own schema so it can be dropped cleanly.

drop schema if exists shop cascade;
create schema shop;
set search_path = shop, public;

create type order_status as enum
    ('pending', 'paid', 'shipped', 'delivered', 'cancelled', 'refunded');

create table customers (
    customer_id  bigint generated always as identity primary key,
    email        text not null unique
                 check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    full_name    text not null,
    city         text,
    state        text not null default 'Maharashtra',
    country      char(2) not null default 'IN',
    created_at   timestamptz not null default now()
);

create table categories (
    category_id  int generated always as identity primary key,
    name         text not null unique,
    parent_id    int references categories (category_id)
);

create table products (
    product_id   bigint generated always as identity primary key,
    category_id  int not null references categories (category_id),
    sku          text not null unique,
    name         text not null,
    unit_price   numeric(10,2) not null check (unit_price >= 0),
    stock        int not null default 0 check (stock >= 0),
    is_active    boolean not null default true,
    created_at   timestamptz not null default now()
);

create table orders (
    order_id      bigint generated always as identity primary key,
    customer_id   bigint not null references customers (customer_id),
    status        order_status not null default 'pending',
    ordered_at    timestamptz not null default now(),
    total_amount  numeric(12,2) not null default 0 check (total_amount >= 0)
);

-- unit_price is a snapshot of the price at purchase time, so later
-- price changes never rewrite history.
create table order_items (
    order_id    bigint not null references orders (order_id) on delete cascade,
    product_id  bigint not null references products (product_id),
    quantity    int not null check (quantity > 0),
    unit_price  numeric(10,2) not null check (unit_price >= 0),
    primary key (order_id, product_id)
);

create table payments (
    payment_id  bigint generated always as identity primary key,
    order_id    bigint not null references orders (order_id),
    method      text not null check (method in ('upi', 'card', 'netbanking', 'cod')),
    amount      numeric(12,2) not null check (amount > 0),
    paid_at     timestamptz not null default now()
);
