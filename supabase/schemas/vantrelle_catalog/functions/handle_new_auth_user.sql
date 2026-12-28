CREATE OR REPLACE FUNCTION vantrelle_catalog.handle_new_auth_user()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  update auth.users
     set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('role','customer')
   where id = new.id
     and not (coalesce(raw_app_meta_data, '{}'::jsonb) ? 'role');

  insert into vantrelle_catalog.customer_accounts (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'))
  on conflict (user_id) do nothing;

  insert into vantrelle_catalog.reward_accounts (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  insert into vantrelle_catalog.carts (user_id)
  values (new.id);

  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."handle_new_auth_user"() FROM PUBLIC;
