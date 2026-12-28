
create table if not exists vantrelle_catalog.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references vantrelle_catalog.products(id) on delete cascade,
  image_url text not null,
  alt_text text,
  display_order integer not null default 0 check (display_order >= 0),
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists vantrelle_catalog.product_attributes (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references vantrelle_catalog.products(id) on delete cascade,
  attribute_name text not null,
  attribute_value text not null,
  created_at timestamptz not null default now(),
  unique (product_id, attribute_name, attribute_value)
);

create table if not exists vantrelle_catalog.supplier_products (
  id uuid primary key default gen_random_uuid(),
  supplier_id uuid not null references vantrelle_catalog.suppliers(id) on delete cascade,
  product_id uuid not null references vantrelle_catalog.products(id) on delete cascade,
  supplier_sku text,
  supplier_product_url text,
  supplier_cost_pence integer check (supplier_cost_pence is null or supplier_cost_pence >= 0),
  availability_status text not null default 'unknown'
    check (availability_status in ('unknown','in_stock','out_of_stock','discontinued')),
  last_checked_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (supplier_id, product_id),
  unique (supplier_id, supplier_sku)
);

create index if not exists product_images_product_order_idx
  on vantrelle_catalog.product_images (product_id, display_order);
create index if not exists product_attributes_product_idx
  on vantrelle_catalog.product_attributes (product_id);
create index if not exists supplier_products_supplier_idx
  on vantrelle_catalog.supplier_products (supplier_id);
create index if not exists supplier_products_product_idx
  on vantrelle_catalog.supplier_products (product_id);
;
