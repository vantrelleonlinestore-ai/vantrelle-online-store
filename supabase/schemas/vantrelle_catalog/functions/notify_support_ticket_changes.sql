CREATE OR REPLACE FUNCTION vantrelle_catalog.notify_support_ticket_changes()
  RETURNS TRIGGER
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO ''
  AS $function$
begin
  if tg_op = 'INSERT' then
    if new.user_id is not null then
      insert into vantrelle_catalog.notifications
        (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
      values
        (new.user_id, 'support_ticket_created', 'Support request received',
         'We have received your support request ' || coalesce(new.ticket_number, '') || '.',
         '/account/support/' || new.id::text, 'support_ticket', new.id);
    end if;

    insert into vantrelle_catalog.notifications
      (recipient_user_id, audience_role, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    select null, r.role, 'new_support_ticket', 'New support request',
           'A new support request ' || coalesce(new.ticket_number, '') || ' needs attention.',
           '/admin/support/' || new.id::text, 'support_ticket', new.id
    from unnest(array['staff','manager','admin']::text[]) as r(role);

    if new.assigned_to is not null then
      insert into vantrelle_catalog.notifications
        (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
      values
        (new.assigned_to, 'support_ticket_assigned', 'Support request assigned',
         'A support request ' || coalesce(new.ticket_number, '') || ' has been assigned to you.',
         '/staff/support/' || new.id::text, 'support_ticket', new.id);
    end if;
  elsif new.status is distinct from old.status then
    if new.user_id is not null then
      insert into vantrelle_catalog.notifications
        (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
      values
        (new.user_id, 'support_ticket_updated', 'Support request updated',
         'Your support request ' || coalesce(new.ticket_number, '') || ' is now ' || replace(new.status, '_', ' ') || '.',
         '/account/support/' || new.id::text, 'support_ticket', new.id);
    end if;
  elsif new.assigned_to is distinct from old.assigned_to and new.assigned_to is not null then
    insert into vantrelle_catalog.notifications
      (recipient_user_id, notification_type, title, message, action_url, related_entity_type, related_entity_id)
    values
      (new.assigned_to, 'support_ticket_assigned', 'Support request assigned',
       'A support request ' || coalesce(new.ticket_number, '') || ' has been assigned to you.',
       '/staff/support/' || new.id::text, 'support_ticket', new.id);
  end if;
  return new;
end;
$function$;

REVOKE ALL ON FUNCTION "vantrelle_catalog"."notify_support_ticket_changes"() FROM PUBLIC;
