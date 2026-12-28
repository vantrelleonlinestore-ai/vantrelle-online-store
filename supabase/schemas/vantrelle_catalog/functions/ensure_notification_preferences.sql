CREATE OR REPLACE FUNCTION vantrelle_catalog.ensure_notification_preferences()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  insert into vantrelle_catalog.notification_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."ensure_notification_preferences"() FROM PUBLIC;
