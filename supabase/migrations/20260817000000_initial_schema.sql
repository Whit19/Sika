-- Sika Logistics Tracker — Initial Schema
-- Phase 1: core data model (terminals, customers, reps, products, orders,
-- trucks/compartments, loads, inventory, third parties).
--
-- Notes:
--   - Supabase enables the pgcrypto extension by default, which provides
--     gen_random_uuid() used for all primary keys below.
--   - Row Level Security (RLS) is enabled on every table with a permissive
--     "authenticated users can do everything" policy as a Phase 1 starting
--     point. Tighten these once real user roles (rep / dispatcher / ops)
--     are defined.

-- =========================================================
-- TERMINALS
-- =========================================================
create table if not exists terminals (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  city       text,
  created_at timestamptz not null default now()
);

-- =========================================================
-- REPS
-- =========================================================
create table if not exists reps (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  email      text unique,
  created_at timestamptz not null default now()
);

-- =========================================================
-- CUSTOMERS
-- =========================================================
create table if not exists customers (
  id              uuid primary key default gen_random_uuid(),
  terminal_id     uuid references terminals(id) on delete set null,
  name            text not null,
  delivery_window text check (delivery_window in ('24_7', 'business_hours')),
  created_at      timestamptz not null default now()
);

create index if not exists idx_customers_terminal on customers(terminal_id);

-- =========================================================
-- PRODUCTS
-- =========================================================
create table if not exists products (
  id             uuid primary key default gen_random_uuid(),
  code           text not null unique,
  name           text not null,
  wt_per_gallon  numeric(6,2),
  is_seasonal    boolean not null default false,
  created_at     timestamptz not null default now()
);

-- =========================================================
-- THIRD_PARTIES
-- =========================================================
create table if not exists third_parties (
  id            uuid primary key default gen_random_uuid(),
  name          text not null,
  contact_info  text,
  created_at    timestamptz not null default now()
);

-- =========================================================
-- ORDERS
-- =========================================================
create table if not exists orders (
  id          uuid primary key default gen_random_uuid(),
  customer_id uuid not null references customers(id) on delete restrict,
  rep_id      uuid references reps(id) on delete set null,
  order_date  date not null default current_date,
  status      text not null check (status in ('open', 'loaded', 'delivered', 'cancelled')) default 'open',
  is_urgent   boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists idx_orders_customer on orders(customer_id);
create index if not exists idx_orders_rep on orders(rep_id);
create index if not exists idx_orders_status on orders(status);

-- =========================================================
-- ORDER_LINE_ITEMS
-- =========================================================
create table if not exists order_line_items (
  id                  uuid primary key default gen_random_uuid(),
  order_id            uuid not null references orders(id) on delete cascade,
  product_id          uuid not null references products(id) on delete restrict,
  third_party_id      uuid references third_parties(id) on delete set null,
  qty_ordered         numeric(10,2) not null check (qty_ordered >= 0),
  qty_delivered       numeric(10,2) not null default 0 check (qty_delivered >= 0),
  fulfillment_source  text not null check (fulfillment_source in ('own_fleet', 'third_party')) default 'own_fleet',
  created_at          timestamptz not null default now()
);

create index if not exists idx_line_items_order on order_line_items(order_id);
create index if not exists idx_line_items_product on order_line_items(product_id);

-- =========================================================
-- TRUCKS
-- =========================================================
create table if not exists trucks (
  id            uuid primary key default gen_random_uuid(),
  terminal_id   uuid references terminals(id) on delete set null,
  driver_name   text,
  created_at    timestamptz not null default now()
);

create index if not exists idx_trucks_terminal on trucks(terminal_id);

-- =========================================================
-- COMPARTMENTS
-- =========================================================
create table if not exists compartments (
  id                  uuid primary key default gen_random_uuid(),
  truck_id            uuid not null references trucks(id) on delete cascade,
  compartment_no      int not null check (compartment_no > 0),
  capacity_gal        numeric(10,2) not null check (capacity_gal > 0),
  current_product_id  uuid references products(id) on delete set null,
  unique (truck_id, compartment_no)
);

create index if not exists idx_compartments_truck on compartments(truck_id);

-- =========================================================
-- LOADS
-- =========================================================
create table if not exists loads (
  id            uuid primary key default gen_random_uuid(),
  truck_id      uuid references trucks(id) on delete set null,
  load_date     date not null default current_date,
  status        text not null check (status in ('planning', 'loaded', 'in_transit', 'delivered')) default 'planning',
  load_type     text not null check (load_type in ('standard', 'hot_spot')) default 'standard',
  initiated_by  text,
  created_at    timestamptz not null default now()
);

create index if not exists idx_loads_truck on loads(truck_id);

-- =========================================================
-- LOAD_STOPS
-- =========================================================
create table if not exists load_stops (
  id                uuid primary key default gen_random_uuid(),
  load_id           uuid not null references loads(id) on delete cascade,
  order_id          uuid not null references orders(id) on delete restrict,
  compartment_id    uuid references compartments(id) on delete set null,
  sequence          int not null check (sequence > 0),
  gallons           numeric(10,2) not null check (gallons >= 0),
  meter_ticket_ref  text,
  created_at        timestamptz not null default now(),
  unique (load_id, sequence)
);

create index if not exists idx_load_stops_load on load_stops(load_id);
create index if not exists idx_load_stops_order on load_stops(order_id);

-- =========================================================
-- INVENTORY_LEVELS
-- =========================================================
create table if not exists inventory_levels (
  id                 uuid primary key default gen_random_uuid(),
  terminal_id        uuid not null references terminals(id) on delete cascade,
  product_id         uuid not null references products(id) on delete cascade,
  qty_available      numeric(10,2) not null default 0,
  is_backup_reserve  boolean not null default false,
  updated_at         timestamptz not null default now(),
  unique (terminal_id, product_id, is_backup_reserve)
);

create index if not exists idx_inventory_terminal on inventory_levels(terminal_id);
create index if not exists idx_inventory_product on inventory_levels(product_id);

-- =========================================================
-- Row Level Security (starter policy — tighten before real launch)
-- =========================================================
alter table terminals enable row level security;
alter table reps enable row level security;
alter table customers enable row level security;
alter table products enable row level security;
alter table third_parties enable row level security;
alter table orders enable row level security;
alter table order_line_items enable row level security;
alter table trucks enable row level security;
alter table compartments enable row level security;
alter table loads enable row level security;
alter table load_stops enable row level security;
alter table inventory_levels enable row level security;

create policy "Authenticated users can do everything" on terminals
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on reps
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on customers
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on products
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on third_parties
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on orders
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on order_line_items
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on trucks
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on compartments
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on loads
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on load_stops
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
create policy "Authenticated users can do everything" on inventory_levels
  for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');
