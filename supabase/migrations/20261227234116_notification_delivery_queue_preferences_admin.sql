
alter table vantrelle_catalog.notification_preferences
  add column if not exists email_delivery_updates boolean not null default true,
  add column if not exists email_support_updates boolean not null default true,
  add column if not exists email_gift_card_updates boolean not null default true,
  add column if not exists staff_email_alerts boolean not null default true,
  add column if not exists staff_push_alerts boolean not null default false;

create table if not exists vantrelle_catalog.notification_delivery_queue (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references vantrelle_catalog.notifications(id) on delete cascade,
  recipient_user_id uuid not null references auth.users(id) on delete cascade,
  channel text not null check (channel in ('email','push')),
  status text not null default 'queued' check (status in ('queued','processing','sent','failed','skipped')),
  attempts integer not null default 0 check (attempts >= 0),
  next_attempt_at timestamptz not null default now(),
  provider_message_id text,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  sent_at timestamptz,
  unique(notification_id, recipient_user_id, channel)
);

create index if not exists notification_delivery_queue_ready_idx
  on vantrelle_catalog.notification_delivery_queue(channel, status, next_attempt_at)
  where status in ('queued','failed');

alter table vantrelle_catalog.notification_delivery_queue enable row level security;
alter table vantrelle_catalog.notification_delivery_queue force row level security;
revoke all on vantrelle_catalog.notification_delivery_queue from anon, authenticated;
grant all on vantrelle_catalog.notification_delivery_queue to service_role;

create table if not exists vantrelle_catalog.notification_admin_settings (
  id boolean primary key default true check (id),
  email_delivery_enabled boolean not null default true,
  browser_push_delivery_enabled boolean not null default true,
  customer_order_emails_enabled boolean not null default true,
  customer_delivery_emails_enabled boolean not null default true,
  customer_support_emails_enabled boolean not null default true,
  gift_card_emails_enabled boolean not null default true,
  staff_alerts_enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);
insert into vantrelle_catalog.notification_admin_settings(id) values (true)
on conflict (id) do nothing;
alter table vantrelle_catalog.notification_admin_settings enable row level security;
alter table vantrelle_catalog.notification_admin_settings force row level security;
revoke all on vantrelle_catalog.notification_admin_settings from anon, authenticated;
grant all on vantrelle_catalog.notification_admin_settings to service_role;

create or replace function vantrelle_catalog.enqueue_notification_deliveries()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user record;
  v_email_ok boolean;
  v_push_ok boolean;
  v_kind text := lower(new.notification_type);
  v_settings vantrelle_catalog.notification_admin_settings%rowtype;
begin
  select * into v_settings from vantrelle_catalog.notification_admin_settings where id = true;
  if not found then
    return new;
  end if;

  for v_user in
    select u.id
    from auth.users u
    where (new.recipient_user_id is not null and u.id = new.recipient_user_id)
       or (new.recipient_user_id is null and new.audience_role is not null
           and u.raw_app_meta_data ->> 'role' = new.audience_role)
  loop
    select
      case
        when v_kind like '%support%' then coalesce(p.email_support_updates, true)
        when v_kind like '%delivery%' or v_kind like '%shipped%' then coalesce(p.email_delivery_updates, true)
        when v_kind like '%gift%' then coalesce(p.email_gift_card_updates, true)
        when v_kind like '%marketing%' then coalesce(p.email_marketing, false)
        else coalesce(p.email_order_updates, true)
      end,
      case
        when coalesce(new.audience_role, '') in ('staff','manager','admin') then coalesce(p.staff_push_alerts, false)
        else coalesce(p.browser_push_enabled, false)
      end
    into v_email_ok, v_push_ok
    from (select 1) s
    left join vantrelle_catalog.notification_preferences p on p.user_id = v_user.id;

    if coalesce(new.audience_role,'') in ('staff','manager','admin') then
      v_email_ok := coalesce(v_email_ok, true) and coalesce(v_settings.staff_alerts_enabled, true);
    end if;

    if coalesce(v_settings.email_delivery_enabled,false)
       and v_email_ok
       and (coalesce(new.audience_role,'') not in ('staff','manager','admin') or v_settings.staff_alerts_enabled) then
      insert into vantrelle_catalog.notification_delivery_queue(notification_id,recipient_user_id,channel)
      values(new.id,v_user.id,'email') on conflict do nothing;
    end if;

    if coalesce(v_settings.browser_push_delivery_enabled,false) and v_push_ok
       and (coalesce(new.audience_role,'') not in ('staff','manager','admin') or v_settings.staff_alerts_enabled) then
      insert into vantrelle_catalog.notification_delivery_queue(notification_id,recipient_user_id,channel)
      values(new.id,v_user.id,'push') on conflict do nothing;
    end if;
  end loop;
  return new;
end;
$$;

drop trigger if exists enqueue_notification_deliveries on vantrelle_catalog.notifications;
create trigger enqueue_notification_deliveries
after insert on vantrelle_catalog.notifications
for each row execute function vantrelle_catalog.enqueue_notification_deliveries();

create or replace function vantrelle_catalog.guard_notification_preference_updates()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
drop trigger if exists notification_preferences_updated_at on vantrelle_catalog.notification_preferences;
create trigger notification_preferences_updated_at
before update on vantrelle_catalog.notification_preferences
for each row execute function vantrelle_catalog.guard_notification_preference_updates();
;
