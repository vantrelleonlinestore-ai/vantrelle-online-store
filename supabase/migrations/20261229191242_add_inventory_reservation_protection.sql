
create table if not exists vantrelle_catalog.inventory_reservations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references vantrelle_catalog.orders(id) on delete cascade,
  variant_id uuid not null references vantrelle_catalog.product_variants(id),
  quantity integer not null check (quantity > 0),
  status text not null default 'reserved'
    check (status in ('reserved','committed','supplier_accepted','released')),
  expires_at timestamptz not null default (now() + interval '30 minutes'),
  released_reason text,
  supplier_accepted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (order_id, variant_id)
);

create index if not exists inventory_reservations_variant_active_idx
  on vantrelle_catalog.inventory_reservations (variant_id, status, expires_at);

create index if not exists inventory_reservations_order_idx
  on vantrelle_catalog.inventory_reservations (order_id);

alter table vantrelle_catalog.inventory_reservations enable row level security;
revoke all on vantrelle_catalog.inventory_reservations from public, anon, authenticated;

create or replace function vantrelle_catalog.reserve_order_item_inventory()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_variant_id uuid;
  v_stock integer;
  v_allocated integer;
begin
  select v.id, v.stock_quantity
    into v_variant_id, v_stock
  from vantrelle_catalog.product_variants v
  where v.product_id = new.product_id
    and v.sku = new.sku
  for update;

  if v_variant_id is null then
    raise exception 'Inventory could not be reserved for SKU %.', coalesce(new.sku, '(missing)');
  end if;

  update vantrelle_catalog.inventory_reservations
  set status = 'released',
      released_reason = 'Checkout reservation expired',
      updated_at = now()
  where variant_id = v_variant_id
    and status = 'reserved'
    and expires_at <= now();

  select coalesce(sum(r.quantity), 0)::integer
    into v_allocated
  from vantrelle_catalog.inventory_reservations r
  where r.variant_id = v_variant_id
    and (r.status = 'committed'
      or (r.status = 'reserved' and r.expires_at > now()));

  if v_stock - v_allocated < new.quantity then
    raise exception 'Not enough stock remains for SKU %; please update your basket.', new.sku;
  end if;

  insert into vantrelle_catalog.inventory_reservations
    (order_id, variant_id, quantity)
  values
    (new.order_id, v_variant_id, new.quantity);

  return new;
end;
$$;

revoke all on function vantrelle_catalog.reserve_order_item_inventory() from public, anon, authenticated;

create trigger reserve_inventory_after_order_item_insert
after insert on vantrelle_catalog.order_items
for each row execute function vantrelle_catalog.reserve_order_item_inventory();

create or replace function vantrelle_catalog.guard_order_inventory_transition()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'paid' and old.status is distinct from new.status then
    if exists (
      select 1
      from vantrelle_catalog.order_items oi
      left join vantrelle_catalog.inventory_reservations ir
        on ir.order_id = oi.order_id
       and ir.variant_id = (
         select v.id
         from vantrelle_catalog.product_variants v
         where v.product_id = oi.product_id and v.sku = oi.sku
       )
      where oi.order_id = new.id
        and (ir.id is null
          or ir.status <> 'reserved'
          or ir.expires_at <= now())
    ) then
      raise exception 'Inventory reservation is missing or expired; payment cannot complete this order.';
    end if;

    update vantrelle_catalog.inventory_reservations
    set status = 'committed', updated_at = now()
    where order_id = new.id and status = 'reserved' and expires_at > now();

  elsif new.status = 'cancelled' and old.status is distinct from new.status then
    update vantrelle_catalog.inventory_reservations
    set status = 'released',
        released_reason = 'Order cancelled before supplier acceptance',
        updated_at = now()
    where order_id = new.id and status in ('reserved','committed');
  end if;

  return new;
end;
$$;

revoke all on function vantrelle_catalog.guard_order_inventory_transition() from public, anon, authenticated;

create trigger guard_order_inventory_transition
after update of status on vantrelle_catalog.orders
for each row execute function vantrelle_catalog.guard_order_inventory_transition();

create or replace function vantrelle_catalog.guard_succeeded_payment_order()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order_status text;
begin
  if new.status = 'succeeded' and old.status is distinct from new.status then
    select o.status into v_order_status
    from vantrelle_catalog.orders o
    where o.id = new.order_id;

    if v_order_status is distinct from 'paid' then
      raise exception 'A payment can only be marked successful after its order is confirmed paid.';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function vantrelle_catalog.guard_succeeded_payment_order() from public, anon, authenticated;

create trigger guard_succeeded_payment_order
before update of status on vantrelle_catalog.payment_records
for each row execute function vantrelle_catalog.guard_succeeded_payment_order();

create or replace function vantrelle_catalog.mark_inventory_supplier_accepted(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Only the trusted supplier integration can confirm supplier acceptance.';
  end if;

  update vantrelle_catalog.inventory_reservations
  set status = 'supplier_accepted',
      supplier_accepted_at = now(),
      updated_at = now()
  where order_id = p_order_id
    and status = 'committed';

  get diagnostics v_count = row_count;

  if v_count = 0 then
    raise exception 'No committed inventory reservations were found for this order.';
  end if;

  return jsonb_build_object(
    'order_id', p_order_id,
    'reservations_marked_supplier_accepted', v_count
  );
end;
$$;

revoke all on function vantrelle_catalog.mark_inventory_supplier_accepted(uuid) from public, anon, authenticated;
grant execute on function vantrelle_catalog.mark_inventory_supplier_accepted(uuid) to service_role;
