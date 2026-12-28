CREATE OR REPLACE FUNCTION vantrelle_catalog.remove_cart_item (
  p_cart_item_id uuid
)
  RETURNS boolean
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare
  v_deleted integer;
begin
  if auth.uid() is null then
    raise exception 'You must be signed in to remove items from your basket.';
  end if;

  delete from vantrelle_catalog.cart_items ci
  where ci.id = p_cart_item_id
    and exists (
      select 1 from vantrelle_catalog.carts c
      where c.id = ci.cart_id
        and c.user_id = auth.uid()
        and c.status = 'active'
    );

  get diagnostics v_deleted = row_count;
  return v_deleted = 1;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."remove_cart_item"(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."remove_cart_item"(uuid) TO "authenticated";
