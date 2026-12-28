CREATE OR REPLACE FUNCTION vantrelle_catalog.app_role()
  RETURNS text
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  select coalesce((select auth.jwt()) -> 'app_metadata' ->> 'role', 'customer')
$function$;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."app_role"() TO "anon", "authenticated";
