
alter table vantrelle_catalog.inventory_reservations
  drop constraint if exists inventory_reservations_status_check;

alter table vantrelle_catalog.inventory_reservations
  add constraint inventory_reservations_status_check
  check (status in ('reserved','committed','supplier_accepted','supplier_synced','released'));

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
  where v.product_id = new.product_id and v.sku = new.sku
  for update;

  if v_variant_id is null then
    raise exception 'Inventory could not be reserved for SKU %.', coalesce(new.sku, '(missing)');
  end if;

  update vantrelle_catalog.inventory_reservations
  set status = 'released',
      released_reason = 'Checkout reservation expired',
      updated_at = now()
  where variant_id = v_variant_id and status = 'reserved' and expires_at <= now();

  select coalesce(sum(r.quantity), 0)::integer into v_allocated
  from vantrelle_catalog.inventory_reservations r
  where r.variant_id = v_variant_id
    and (r.status in ('committed','supplier_accepted')
      or (r.status = 'reserved' and r.expires_at > now()));

  if v_stock - v_allocated < new.quantity then
    raise exception 'Not enough stock remains for SKU %; please update your basket.', new.sku;
  end if;

  insert into vantrelle_catalog.inventory_reservations(order_id,variant_id,quantity)
  values(new.order_id,v_variant_id,new.quantity);

  return new;
end;
$$;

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
  set status='supplier_accepted', supplier_accepted_at=now(), updated_at=now()
  where order_id=p_order_id and status='committed';

  get diagnostics v_count = row_count;

  if v_count = 0 then
    if exists (
      select 1 from vantrelle_catalog.inventory_reservations
      where order_id=p_order_id and status in ('supplier_accepted','supplier_synced')
    ) then
      return jsonb_build_object('order_id',p_order_id,'already_supplier_accepted',true);
    end if;
    raise exception 'No committed inventory reservations were found for this order.';
  end if;

  return jsonb_build_object('order_id',p_order_id,'reservations_marked_supplier_accepted',v_count);
end;
$$;

create or replace function vantrelle_catalog.mark_inventory_supplier_stock_synced(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Only the trusted supplier integration can confirm a stock refresh.';
  end if;

  update vantrelle_catalog.inventory_reservations
  set status='supplier_synced', updated_at=now()
  where order_id=p_order_id and status='supplier_accepted';

  get diagnostics v_count = row_count;

  if v_count = 0 then
    if exists (
      select 1 from vantrelle_catalog.inventory_reservations
      where order_id=p_order_id and status='supplier_synced'
    ) then
      return jsonb_build_object('order_id',p_order_id,'already_stock_synced',true);
    end if;
    raise exception 'No supplier-accepted reservations were found for this order.';
  end if;

  return jsonb_build_object('order_id',p_order_id,'reservations_marked_stock_synced',v_count);
end;
$$;

revoke all on function vantrelle_catalog.mark_inventory_supplier_stock_synced(uuid) from public, anon, authenticated;
grant execute on function vantrelle_catalog.mark_inventory_supplier_stock_synced(uuid) to service_role;
