CREATE OR REPLACE FUNCTION vantrelle_catalog.notify_delivery_changes()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
declare
  v_user_id uuid;
  v_order_number text;
  v_title text;
  v_message text;
begin
  if tg_op = 'UPDATE' and new.delivery_status is not distinct from old.delivery_status then
    return new;
  end if;

  if new.delivery_status not in ('dispatched','in_transit','delivered','failed','returned') then
    return new;
  end if;

  select o.user_id, o.order_number
    into v_user_id, v_order_number
  from vantrelle_catalog.orders o
  where o.id = new.order_id;

  v_title := case new.delivery_status
    when 'dispatched' then 'Your order has been dispatched'
    when 'in_transit' then 'Your order is on its way'
    when 'delivered' then 'Your order has been delivered'
    when 'failed' then 'Delivery update'
    when 'returned' then 'Delivery returned'
  end;

  v_message := case new.delivery_status
    when 'dispatched' then 'Order ' || coalesce(v_order_number, '') || ' has been dispatched.'
    when 'in_transit' then 'Order ' || coalesce(v_order_number, '') || ' is in transit.'
    when 'delivered' then 'Order ' || coalesce(v_order_number, '') || ' has been delivered.'
    when 'failed' then 'There is a delivery issue with order ' || coalesce(v_order_number, '') || '. Please contact support if you need help.'
    when 'returned' then 'The delivery for order ' || coalesce(v_order_number, '') || ' has been marked as returned.'
  end;

  if v_user_id is not null then
    insert into vantrelle_catalog.notifications
      (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    values
      (v_user_id, 'delivery_' || new.delivery_status, v_title, v_message,
       '/account/orders/' || new.order_id::text, 'order', new.order_id);
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."notify_delivery_changes"() FROM PUBLIC;
