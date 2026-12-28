
create table if not exists vantrelle_catalog.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references vantrelle_catalog.products(id) on delete cascade,
  sku text unique,
  option_name text not null,
  option_value text not null,
  stock_quantity integer not null default 0 check (stock_quantity >= 0),
  created_at timestamptz not null default now()
);
create table if not exists vantrelle_catalog.promotions (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  description text,
  discount_type text not null check (discount_type in ('percentage','fixed_pence')),
  discount_value integer not null check (discount_value > 0),
  starts_at timestamptz,
  ends_at timestamptz,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);
create table if not exists vantrelle_catalog.shipping_methods (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  description text,
  price_pence integer not null default 0 check (price_pence >= 0),
  currency text not null default 'GBP' check (currency = 'GBP'),
  estimated_min_days integer check (estimated_min_days is null or estimated_min_days >= 0),
  estimated_max_days integer check (estimated_max_days is null or estimated_max_days >= 0),
  is_active boolean not null default false,
  check (estimated_max_days is null or estimated_min_days is null or estimated_max_days >= estimated_min_days)
);
create index if not exists product_variants_product_id_idx on vantrelle_catalog.product_variants(product_id);
create index if not exists promotions_active_idx on vantrelle_catalog.promotions(is_active);
;
