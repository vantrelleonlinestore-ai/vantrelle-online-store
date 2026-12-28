
-- VANTRELLE notification automation: secure in-site notifications from core business events.
-- Existing notification tables and RLS policies are retained.

-- Allow a signed-in user to change only the read timestamp; content remains server-managed.
grant update (read_at) on table vantrelle_catalog.notifications to authenticated;

create index if not exists notifications_user_unread_idx
  on vantrelle_catalog.notifications (recipient_user_id, created_at desc)
  where recipient_user_id is not null and read_at is null;

create index if not exists notifications_role_unread_idx
  on vantrelle_catalog.notifications (audience_role, created_at desc)
  where audience_role is not null and read_at is null;

-- Ensure every new account starts with default notification preferences.
create or replace function vantrelle_catalog.ensure_notification_preferences()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into vantrelle_catalog.notification_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke all on function vantrelle_catalog.ensure_notification_preferences() from public, anon, authenticated;

drop trigger if exists create_notification_preferences_after_signup on auth.users;
create trigger create_notification_preferences_after_signup
after insert on auth.users
for each row execute function vantrelle_catalog.ensure_notification_preferences();

-- New orders and order status changes.
create or replace function vantrelle_catalog.notify_order_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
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
$$;

revoke all on function vantrelle_catalog.notify_order_changes() from public, anon, authenticated;
drop trigger if exists notify_order_changes on vantrelle_catalog.orders;
create trigger notify_order_changes
after insert or update of status on vantrelle_catalog.orders
for each row execute function vantrelle_catalog.notify_order_changes();

-- Dispatch, tracking and delivery updates.
create or replace function vantrelle_catalog.notify_delivery_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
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
$$;

revoke all on function vantrelle_catalog.notify_delivery_changes() from public, anon, authenticated;
drop trigger if exists notify_delivery_changes on vantrelle_catalog.order_deliveries;
create trigger notify_delivery_changes
after insert or update of delivery_status on vantrelle_catalog.order_deliveries
for each row execute function vantrelle_catalog.notify_delivery_changes();

-- Support ticket confirmations, staff alerts and status updates.
create or replace function vantrelle_catalog.notify_support_ticket_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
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
$$;

revoke all on function vantrelle_catalog.notify_support_ticket_changes() from public, anon, authenticated;
drop trigger if exists notify_support_ticket_changes on vantrelle_catalog.support_tickets;
create trigger notify_support_ticket_changes
after insert or update of status, assigned_to on vantrelle_catalog.support_tickets
for each row execute function vantrelle_catalog.notify_support_ticket_changes();

-- Gift-card payment and email-delivery status updates for the purchaser.
create or replace function vantrelle_catalog.notify_gift_card_changes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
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
$$;

revoke all on function vantrelle_catalog.notify_gift_card_changes() from public, anon, authenticated;
drop trigger if exists notify_gift_card_changes on vantrelle_catalog.gift_cards;
create trigger notify_gift_card_changes
after insert or update of paid_at, delivery_status on vantrelle_catalog.gift_cards
for each row execute function vantrelle_catalog.notify_gift_card_changes();
;
