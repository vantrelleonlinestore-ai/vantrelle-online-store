CREATE OR REPLACE FUNCTION vantrelle_catalog.enqueue_notification_deliveries()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_user record;
  v_email_ok boolean;
  v_push_ok boolean;
  v_kind text := lower(new.notification_type);
  v_role text := coalesce(new.audience_role, '');
  v_settings vantrelle_catalog.notification_admin_settings%rowtype;
  v_category_enabled boolean := true;
begin
  select * into v_settings from vantrelle_catalog.notification_admin_settings where id = true;
  if not found then return new; end if;
  if v_kind like '%support%' then v_category_enabled := v_settings.customer_support_emails_enabled;
  elsif v_kind like '%delivery%' or v_kind like '%shipped%' then v_category_enabled := v_settings.customer_delivery_emails_enabled;
  elsif v_kind like '%gift%' then v_category_enabled := v_settings.gift_card_emails_enabled;
  else v_category_enabled := v_settings.customer_order_emails_enabled; end if;

  for v_user in
    select u.id from auth.users u
    where (new.recipient_user_id is not null and u.id = new.recipient_user_id)
       or (new.recipient_user_id is null and new.audience_role is not null and u.raw_app_meta_data ->> 'role' = new.audience_role)
  loop
    select
      case when v_role in ('staff','manager','admin') then coalesce(p.staff_email_alerts,true)
           when v_kind like '%support%' then coalesce(p.email_support_updates,true)
           when v_kind like '%delivery%' or v_kind like '%shipped%' then coalesce(p.email_delivery_updates,true)
           when v_kind like '%gift%' then coalesce(p.email_gift_card_updates,true)
           when v_kind like '%marketing%' then coalesce(p.email_marketing,false)
           else coalesce(p.email_order_updates,true) end,
      case when v_role in ('staff','manager','admin') then coalesce(p.staff_push_alerts,false)
           else coalesce(p.browser_push_enabled,false) end
    into v_email_ok,v_push_ok
    from (select 1) s left join vantrelle_catalog.notification_preferences p on p.user_id=v_user.id;

    if coalesce(v_settings.email_delivery_enabled,false)
       and (v_role not in ('staff','manager','admin') or coalesce(v_settings.staff_alerts_enabled,false))
       and (v_role in ('staff','manager','admin') or coalesce(v_category_enabled,false))
       and v_email_ok then
      insert into vantrelle_catalog.notification_delivery_queue(notification_id,recipient_user_id,channel)
      values(new.id,v_user.id,'email') on conflict do nothing;
    end if;
    if coalesce(v_settings.browser_push_delivery_enabled,false)
       and (v_role not in ('staff','manager','admin') or coalesce(v_settings.staff_alerts_enabled,false))
       and v_push_ok then
      insert into vantrelle_catalog.notification_delivery_queue(notification_id,recipient_user_id,channel)
      values(new.id,v_user.id,'push') on conflict do nothing;
    end if;
  end loop;
  return new;
end;
$function$;
