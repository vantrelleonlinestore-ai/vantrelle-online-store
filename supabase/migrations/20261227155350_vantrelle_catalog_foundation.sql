create schema vantrelle_catalog;
create table vantrelle_catalog.categories (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 slug text not null unique,
 created_at timestamptz not null default now()
);
create table vantrelle_catalog.suppliers (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 website text,
 created_at timestamptz not null default now()
);
create table vantrelle_catalog.products (
 id uuid primary key default gen_random_uuid(),
 category_id uuid references vantrelle_catalog.categories(id),
 supplier_id uuid references vantrelle_catalog.suppliers(id),
 name text not null,
 slug text not null unique,
 description text,
 price_pence integer not null check (price_pence >= 0),
 currency text not null default 'GBP' check (currency = 'GBP'),
 image_url text,
 status text not null default 'draft' check (status in ('draft','active','archived')),
 created_at timestamptz not null default now()
);
create table vantrelle_catalog.membership_tiers (
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 colour text not null,
 description text
);
insert into vantrelle_catalog.membership_tiers (name,colour,description) values
 ('Blue','blue','Everyday customer membership'),
 ('Purple','purple','Verified employee membership'),
 ('Gold','gold','Eligible manager or director membership');;
