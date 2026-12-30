
create table if not exists vantrelle_catalog.cj_api_tokens (
  id text primary key default 'cj',
  access_token text not null,
  refresh_token text not null,
  access_token_expires_at timestamptz not null,
  refresh_token_expires_at timestamptz not null,
  updated_at timestamptz not null default now(),
  constraint cj_api_tokens_singleton check (id = 'cj')
);

alter table vantrelle_catalog.cj_api_tokens enable row level security;
alter table vantrelle_catalog.cj_api_tokens force row level security;

revoke all on table vantrelle_catalog.cj_api_tokens from public, anon, authenticated;
grant select, insert, update, delete on table vantrelle_catalog.cj_api_tokens to service_role;
