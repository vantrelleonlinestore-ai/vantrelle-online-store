
create table if not exists vantrelle_catalog.product_collections (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  slug text not null unique,
  description text,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  starts_at timestamptz,
  ends_at timestamptz,
  display_order integer not null default 0 check (display_order >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);

create table if not exists vantrelle_catalog.collection_products (
  collection_id uuid not null references vantrelle_catalog.product_collections(id) on delete cascade,
  product_id uuid not null references vantrelle_catalog.products(id) on delete cascade,
  display_order integer not null default 0 check (display_order >= 0),
  created_at timestamptz not null default now(),
  primary key (collection_id, product_id)
);

create table if not exists vantrelle_catalog.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  variant_id uuid not null references vantrelle_catalog.product_variants(id) on delete restrict,
  movement_type text not null check (movement_type in ('opening_stock','restock','sale','return','damage','correction')),
  quantity_change integer not null check (quantity_change <> 0),
  note text,
  reference_type text,
  reference_id uuid,
  created_at timestamptz not null default now()
);

create index if not exists collection_products_product_idx
  on vantrelle_catalog.collection_products (product_id);
create index if not exists inventory_movements_variant_created_idx
  on vantrelle_catalog.inventory_movements (variant_id, created_at desc);
create index if not exists product_collections_status_order_idx
  on vantrelle_catalog.product_collections (status, display_order);
;
