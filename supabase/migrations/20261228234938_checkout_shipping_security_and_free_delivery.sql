
update vantrelle_catalog.shipping_methods
set description='UK standard delivery, estimated 3–5 days.',
    price_pence=399, estimated_min_days=3, estimated_max_days=5,
    minimum_order_total_pence=null, is_active=true
where name='UK Standard Delivery';

update vantrelle_catalog.shipping_methods
set description='UK express delivery, estimated 1–2 days.',
    price_pence=699, estimated_min_days=1, estimated_max_days=2,
    minimum_order_total_pence=null, is_active=true
where name='UK Express Delivery';

update vantrelle_catalog.shipping_methods
set description='Free UK standard delivery on product subtotals of £50.00 or more; estimated 3–5 days.',
    price_pence=0, estimated_min_days=3, estimated_max_days=5,
    minimum_order_total_pence=5000, is_active=true
where name='UK Free Standard Delivery';

create or replace function vantrelle_catalog.create_checkout_order(
  p_shipping_method_id uuid,
  p_recipient_name text,
  p_address_line_1 text,
  p_address_line_2 text,
  p_city text,
  p_county text,
  p_postcode text,
  p_country_code text default 'GB'
)
returns jsonb
language plpgsql
security definer
set search_path=''
as $function$
declare
  v_user_id uuid;
  v_cart_id uuid;
  v_subtotal integer;
  v_shipping integer;
  v_total integer;
  v_shipping_method_id uuid;
  v_shipping_name text;
  v_order_id uuid;
  v_order_number text;
  v_cart_line_count integer;
  v_valid_line_count integer;
begin
  v_user_id:=auth.uid();
  if v_user_id is null then raise exception 'You must be signed in to check out.'; end if;
  if nullif(trim(coalesce(p_recipient_name,'')),'') is null
     or nullif(trim(coalesce(p_address_line_1,'')),'') is null
     or nullif(trim(coalesce(p_city,'')),'') is null
     or nullif(trim(coalesce(p_postcode,'')),'') is null then
    raise exception 'Please provide the recipient name and full UK delivery address.';
  end if;
  if upper(coalesce(p_country_code,'GB'))<>'GB' then
    raise exception 'VANTRELLE checkout currently supports UK delivery only.';
  end if;

  select c.id into v_cart_id
  from vantrelle_catalog.carts c
  where c.user_id=v_user_id and c.status='active'
  for update;
  if v_cart_id is null then raise exception 'Your basket is empty or no active basket exists.'; end if;

  select count(*) into v_cart_line_count
  from vantrelle_catalog.cart_items ci where ci.cart_id=v_cart_id;
  if v_cart_line_count=0 then raise exception 'Your basket is empty.'; end if;

  perform 1
  from vantrelle_catalog.cart_items ci
  join vantrelle_catalog.product_variants v
    on v.id=ci.variant_id and v.product_id=ci.product_id
  where ci.cart_id=v_cart_id
  for update of v;

  select count(*),
         coalesce(sum(coalesce(v.price_pence,p.price_pence)::bigint*ci.quantity),0)::integer
    into v_valid_line_count,v_subtotal
  from vantrelle_catalog.cart_items ci
  join vantrelle_catalog.products p on p.id=ci.product_id
  join vantrelle_catalog.product_variants v
    on v.id=ci.variant_id and v.product_id=ci.product_id
  where ci.cart_id=v_cart_id and p.status='active'
    and ci.quantity between 1 and 99
    and v.stock_quantity>=ci.quantity
    and coalesce(v.price_pence,p.price_pence)>0;

  if v_valid_line_count<>v_cart_line_count then
    raise exception 'One or more basket items are unavailable, have no price, or are out of stock.';
  end if;
  if v_subtotal<=0 then raise exception 'Your basket total must be greater than zero.'; end if;

  select sm.id,sm.name,sm.price_pence
    into v_shipping_method_id,v_shipping_name,v_shipping
  from vantrelle_catalog.shipping_methods sm
  where sm.id=p_shipping_method_id and sm.is_active=true;
  if v_shipping_method_id is null then raise exception 'Please choose an available delivery method.'; end if;

  if v_shipping_name='UK Standard Delivery' and v_subtotal>=5000 then
    select sm.id,sm.name,sm.price_pence
      into v_shipping_method_id,v_shipping_name,v_shipping
    from vantrelle_catalog.shipping_methods sm
    where sm.name='UK Free Standard Delivery' and sm.is_active=true;
  elsif v_shipping_name='UK Free Standard Delivery' and v_subtotal<5000 then
    raise exception 'Free delivery is available on product subtotals of £50.00 or more.';
  end if;
  if v_shipping_method_id is null then raise exception 'The qualifying free delivery option is not currently available.'; end if;

  v_total:=v_subtotal+v_shipping;
  insert into vantrelle_catalog.orders
    (user_id,status,subtotal_pence,shipping_pence,discount_pence,total_pence,currency)
  values (v_user_id,'pending',v_subtotal,v_shipping,0,v_total,'GBP')
  returning id,order_number into v_order_id,v_order_number;

  insert into vantrelle_catalog.order_items
    (order_id,product_id,product_name,sku,quantity,unit_price_pence,line_total_pence)
  select v_order_id,p.id,p.name,v.sku,ci.quantity,
         coalesce(v.price_pence,p.price_pence),
         coalesce(v.price_pence,p.price_pence)*ci.quantity
  from vantrelle_catalog.cart_items ci
  join vantrelle_catalog.products p on p.id=ci.product_id
  join vantrelle_catalog.product_variants v
    on v.id=ci.variant_id and v.product_id=ci.product_id
  where ci.cart_id=v_cart_id;

  insert into vantrelle_catalog.order_deliveries
    (order_id,shipping_method_id,recipient_name,address_line_1,address_line_2,
     city,county,postcode,country_code)
  values (v_order_id,v_shipping_method_id,trim(p_recipient_name),trim(p_address_line_1),
    nullif(trim(coalesce(p_address_line_2,'')),''),
    trim(p_city),nullif(trim(coalesce(p_county,'')),''),
    upper(trim(p_postcode)),'GB');

  insert into vantrelle_catalog.payment_records(order_id,provider,status,amount_pence,currency)
  values(v_order_id,'stripe','pending',v_total,'GBP');

  update vantrelle_catalog.carts
  set status='converted',updated_at=now()
  where id=v_cart_id and user_id=v_user_id;

  return jsonb_build_object(
    'order_id',v_order_id,'order_number',v_order_number,
    'subtotal_pence',v_subtotal,'shipping_pence',v_shipping,
    'total_pence',v_total,'currency','GBP',
    'shipping_method_id',v_shipping_method_id,'payment_status','pending'
  );
end;
$function$;

revoke all on function vantrelle_catalog.create_checkout_order(uuid,text,text,text,text,text,text,text) from public,anon;
grant execute on function vantrelle_catalog.create_checkout_order(uuid,text,text,text,text,text,text,text) to authenticated;

alter view vantrelle_catalog.cart_totals set (security_invoker=true);
alter view vantrelle_catalog.staff_dashboard_summary set (security_invoker=true);
alter view vantrelle_catalog.manager_dashboard_summary set (security_invoker=true);
alter view vantrelle_catalog.admin_dashboard_summary set (security_invoker=true);
