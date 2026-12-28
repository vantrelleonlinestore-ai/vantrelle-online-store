CREATE OR REPLACE FUNCTION vantrelle_catalog.update_cart_item_quantity (
  p_cart_item_id uuid,
  p_quantity     integer
)
  RETURNS boolean
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_updated integer;
begin
  if auth.uid() is null then
    raise exception 'You must be signed in to update your basket.';
  end if;

  if p_quantity is null or p_quantity < 1 or p_quantity > 99 then
    raise exception 'Quantity must be between 1 and 99.';
  end if;

  update vantrelle_catalog.cart_items ci
  set quantity = p_quantity, updated_at = now()
  where ci.id = p_cart_item_id
    and exists (
      select 1 from vantrelle_catalog.carts c
      where c.id = ci.cart_id
        and c.user_id = auth.uid()
        and c.status = 'active'
    );

  get diagnostics v_updated = row_count;
  return v_updated = 1;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."update_cart_item_quantity"(uuid, integer) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."update_cart_item_quantity"(uuid, integer) TO "authenticated";
