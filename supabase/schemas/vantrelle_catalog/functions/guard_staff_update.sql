CREATE OR REPLACE FUNCTION vantrelle_catalog.guard_staff_update()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SET search_path TO ''
  AS $function$
declare allowed text[] := tg_argv;
begin
  if current_user <> 'authenticated' or vantrelle_catalog.is_manager() then
    return new;
  end if;
  if (to_jsonb(new) - allowed) is distinct from (to_jsonb(old) - allowed) then
    raise exception 'Staff may only change: %', array_to_string(allowed, ', ')
      using errcode = '42501';
  end if;
  return new;
end $function$;
