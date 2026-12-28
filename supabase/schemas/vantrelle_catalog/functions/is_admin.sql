CREATE OR REPLACE FUNCTION vantrelle_catalog.is_admin()
  RETURNS boolean
  LANGUAGE sql
  STABLE
  SET search_path TO ''
  AS $function$
  select vantrelle_catalog.app_role() = 'admin'
$function$;

GRANT EXECUTE ON FUNCTION "vantrelle_catalog"."is_admin"() TO "anon", "authenticated";
