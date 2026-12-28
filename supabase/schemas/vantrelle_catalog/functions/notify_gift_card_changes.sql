CREATE OR REPLACE FUNCTION vantrelle_catalog.notify_gift_card_changes()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if new.purchaser_user_id is null then
    return new;
  end if;

  if (tg_op = 'INSERT' and new.paid_at is not null)
     or (tg_op = 'UPDATE' and old.paid_at is null and new.paid_at is not null) then
    insert into vantrelle_catalog.notifications
      (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    values
      (new.purchaser_user_id, 'gift_card_paid', 'Gift card payment confirmed',
       'Your gift card payment has been confirmed.',
       '/account/gift-cards', 'gift_card', new.id);
  end if;

  if (tg_op = 'INSERT' and new.delivery_status in ('sent','failed'))
     or (tg_op = 'UPDATE' and new.delivery_status is distinct from old.delivery_status
         and new.delivery_status in ('sent','failed')) then
    insert into vantrelle_catalog.notifications
      (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    values
      (new.purchaser_user_id,
       case new.delivery_status when 'sent' then 'gift_card_sent' else 'gift_card_delivery_failed' end,
       case new.delivery_status when 'sent' then 'Gift card email sent' else 'Gift card email needs attention' end,
       case new.delivery_status when 'sent' then 'Your gift card email has been sent.' else 'We could not send your gift card email yet. Our team will look into it.' end,
       '/account/gift-cards', 'gift_card', new.id);
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."notify_gift_card_changes"() FROM PUBLIC;
