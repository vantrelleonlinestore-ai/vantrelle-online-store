CREATE OR REPLACE FUNCTION vantrelle_catalog.notify_order_changes()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_title text;
  v_message text;
begin
  if tg_op = 'INSERT' then
    if new.user_id is not null then
      insert into vantrelle_catalog.notifications
        (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
      values
        (new.user_id, 'order_placed', 'Order received',
         'We have received your order ' || coalesce(new.order_number, ''),
         '/account/orders/' || new.id::text, 'order', new.id);
    end if;

    insert into vantrelle_catalog.notifications
      (recipient_user_id, audience_role, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    select null, r.role, 'new_order', 'New order received',
           'A new order ' || coalesce(new.order_number, '') || ' has been placed.',
           '/admin/orders/' || new.id::text, 'order', new.id
    from unnest(array['staff','manager','admin']::text[]) as r(role);

    return new;
  end if;

  if new.status is distinct from old.status then
    v_title := case new.status
      when 'paid' then 'Payment confirmed'
      when 'processing' then 'Order being prepared'
      when 'shipped' then 'Order dispatched'
      when 'delivered' then 'Order delivered'
      when 'cancelled' then 'Order cancelled'
      when 'refunded' then 'Order refunded'
      else 'Order updated'
    end;
    v_message := case new.status
      when 'paid' then 'Payment for order ' || coalesce(new.order_number, '') || ' has been confirmed.'
      when 'processing' then 'Your order ' || coalesce(new.order_number, '') || ' is being prepared.'
      when 'shipped' then 'Your order ' || coalesce(new.order_number, '') || ' has been dispatched.'
      when 'delivered' then 'Your order ' || coalesce(new.order_number, '') || ' has been marked as delivered.'
      when 'cancelled' then 'Your order ' || coalesce(new.order_number, '') || ' has been cancelled.'
      when 'refunded' then 'Your order ' || coalesce(new.order_number, '') || ' has been refunded.'
      else 'The status of order ' || coalesce(new.order_number, '') || ' has changed to ' || new.status || '.'
    end;

    if new.user_id is not null then
      insert into vantrelle_catalog.notifications
        (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
      values
        (new.user_id, 'order_' || new.status, v_title, v_message,
         '/account/orders/' || new.id::text, 'order', new.id);
    end if;
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."notify_order_changes"() FROM PUBLIC;
