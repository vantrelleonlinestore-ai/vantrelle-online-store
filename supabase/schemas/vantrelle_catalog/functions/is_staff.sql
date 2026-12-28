CREATE OR REPLACE FUNCTION vantrelle_catalog.is_staff()
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  select vantrelle_catalog.app_role() in ('staff','manager','admin')
$function$;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."is_staff"() TO "anon", "authenticated";
