
create table if not exists vantrelle_catalog.customer_accounts (
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.memberships (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 tier_id uuid not null references vantrelle_catalog.membership_tiers(id),
 card_number char(16) not null unique default lpad(floor(random() * 10000000000000000)::bigint::text,16,'0'),
 status text not null default 'pending' check(status in ('pending','active','suspended','expired')),
 issued_at timestamptz, expires_at timestamptz, created_at timestamptz not null default now()
);
create index if not exists memberships_user_id_idx on vantrelle_catalog.memberships(user_id);
create table if not exists vantrelle_catalog.business_memberships (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 business_name text not null, business_email text,
 requested_tier text not null default 'purple' check(requested_tier in ('purple','gold','emergency_services')),
 verification_status text not null default 'pending' check(verification_status in ('pending','approved','rejected','needs_information')),
 reviewed_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.reward_accounts (
 user_id uuid primary key references auth.users(id) on delete cascade,
 points_balance bigint not null default 0 check(points_balance >= 0),
 cash_balance_pence bigint not null default 0 check(cash_balance_pence >= 0),
 gift_card_balance_pence bigint not null default 0 check(gift_card_balance_pence >= 0),
 updated_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.reward_transactions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 reward_type text not null check(reward_type in ('points','cash','gift_card')),
 amount bigint not null check(amount <> 0), reason text not null,
 reference_type text, reference_id uuid, created_at timestamptz not null default now()
);
create index if not exists reward_transactions_user_created_idx on vantrelle_catalog.reward_transactions(user_id,created_at desc);
create table if not exists vantrelle_catalog.gift_cards (
 id uuid primary key default gen_random_uuid(), code_hash text not null unique,
 initial_value_pence integer not null check(initial_value_pence > 0),
 remaining_value_pence integer not null check(remaining_value_pence >= 0 and remaining_value_pence <= initial_value_pence),
 currency text not null default 'GBP' check(currency='GBP'),
 status text not null default 'inactive' check(status in ('inactive','active','redeemed','expired','cancelled')),
 expires_at timestamptz, created_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.orders (
 id uuid primary key default gen_random_uuid(), order_number text not null unique,
 user_id uuid references auth.users(id) on delete set null,
 status text not null default 'pending' check(status in ('pending','paid','processing','shipped','delivered','cancelled','refunded')),
 subtotal_pence integer not null default 0 check(subtotal_pence >= 0),
 shipping_pence integer not null default 0 check(shipping_pence >= 0),
 discount_pence integer not null default 0 check(discount_pence >= 0),
 total_pence integer not null default 0 check(total_pence >= 0),
 currency text not null default 'GBP' check(currency='GBP'), created_at timestamptz not null default now()
);
create index if not exists orders_user_created_idx on vantrelle_catalog.orders(user_id,created_at desc);
create table if not exists vantrelle_catalog.order_items (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references vantrelle_catalog.orders(id) on delete cascade,
 product_id uuid references vantrelle_catalog.products(id) on delete set null,
 product_name text not null, sku text, quantity integer not null check(quantity > 0),
 unit_price_pence integer not null check(unit_price_pence >= 0),
 line_total_pence integer not null check(line_total_pence >= 0), created_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.payment_records (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references vantrelle_catalog.orders(id) on delete restrict,
 provider text not null, provider_reference text,
 status text not null default 'pending' check(status in ('pending','succeeded','failed','refunded')),
 amount_pence integer not null check(amount_pence >= 0),
 currency text not null default 'GBP' check(currency='GBP'), created_at timestamptz not null default now()
);
create index if not exists payment_records_order_idx on vantrelle_catalog.payment_records(order_id);
;
