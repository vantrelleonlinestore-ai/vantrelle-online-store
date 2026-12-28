CREATE OR REPLACE FUNCTION vantrelle_catalog.add_to_cart (
  p_product_id uuid,
  p_variant_id uuid,
  p_quantity   integer DEFAULT 1
)
  RETURNS uuid
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_user_id uuid;
  v_cart_id uuid;
  v_cart_item_id uuid;
begin
  v_user_id := auth.uid();

  if v_user_id is null then
    raise exception 'You must be signed in to add items to your basket.';
  end if;

  if p_quantity is null or p_quantity < 1 or p_quantity > 99 then
    raise exception 'Quantity must be between 1 and 99.';
  end if;

  insert into vantrelle_catalog.carts (user_id, status, currency)
  values (v_user_id, 'active', 'GBP')
  on conflict (user_id) where status = 'active'
  do update set updated_at = now()
  returning id into v_cart_id;

  insert into vantrelle_catalog.cart_items
    (cart_id, product_id, variant_id, quantity)
  values
    (v_cart_id, p_product_id, p_variant_id, p_quantity)
  on conflict (cart_id, product_id, variant_id)
  do update set
    quantity = vantrelle_catalog.cart_items.quantity + excluded.quantity,
    updated_at = now()
  returning id into v_cart_item_id;

  return v_cart_item_id;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."add_to_cart"(uuid, uuid, integer) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."add_to_cart"(uuid, uuid, integer) TO "authenticated";
