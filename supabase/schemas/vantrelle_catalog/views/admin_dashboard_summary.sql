CREATE VIEW "vantrelle_catalog"."admin_dashboard_summary" WITH (security_invoker=true) AS  SELECT ( SELECT count(*) AS count
           FROM vantrelle_catalog.customer_accounts) AS customer_accounts,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.products) AS products,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.suppliers) AS suppliers,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.orders) AS orders,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.payment_records) AS payment_records,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.support_tickets
          WHERE (support_tickets.status <> ALL (ARRAY['closed'::text, 'resolved'::text]))) AS open_support_tickets,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.business_memberships
          WHERE (business_memberships.verification_status = 'pending'::text)) AS pending_business_verifications,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.memberships
          WHERE (memberships.status = 'pending'::text)) AS pending_memberships,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.reward_transactions) AS reward_transactions,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.gift_card_transactions) AS gift_card_transactions;

GRANT SELECT ON TABLE "vantrelle_catalog"."admin_dashboard_summary" TO "authenticated";
