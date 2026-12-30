create or replace view vantrelle_catalog.staff_dashboard_summary
with (security_invoker = true)
as
select
  (select count(*) from vantrelle_catalog.orders
   where orders.status <> all (array['delivered'::text, 'cancelled'::text, 'refunded'::text])) as active_orders,
  (select count(*) from vantrelle_catalog.support_tickets
   where support_tickets.status <> all (array['closed'::text, 'resolved'::text])) as open_support_tickets,
  (select count(*) from vantrelle_catalog.admin_tasks
   where admin_tasks.status = 'open'::text) as open_tasks
where vantrelle_catalog.is_staff();

create or replace view vantrelle_catalog.admin_dashboard_summary
with (security_invoker = true)
as
select
  (select count(*) from vantrelle_catalog.customer_accounts) as customer_accounts,
  (select count(*) from vantrelle_catalog.products) as products,
  (select count(*) from vantrelle_catalog.suppliers) as suppliers,
  (select count(*) from vantrelle_catalog.orders) as orders,
  (select count(*) from vantrelle_catalog.payment_records) as payment_records,
  (select count(*) from vantrelle_catalog.support_tickets
   where support_tickets.status <> all (array['closed'::text, 'resolved'::text])) as open_support_tickets,
  (select count(*) from vantrelle_catalog.business_memberships
   where business_memberships.verification_status = 'pending'::text) as pending_business_verifications,
  (select count(*) from vantrelle_catalog.memberships
   where memberships.status = 'pending'::text) as pending_memberships,
  (select count(*) from vantrelle_catalog.reward_transactions) as reward_transactions,
  (select count(*) from vantrelle_catalog.gift_card_transactions) as gift_card_transactions
where vantrelle_catalog.is_admin();