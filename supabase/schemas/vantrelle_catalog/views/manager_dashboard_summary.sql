CREATE VIEW "vantrelle_catalog"."manager_dashboard_summary" WITH (security_invoker=true) AS  SELECT ( SELECT count(*) AS count
           FROM vantrelle_catalog.products) AS total_products,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.products
          WHERE (products.status = 'active'::text)) AS active_products,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.suppliers) AS total_suppliers,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.orders
          WHERE (orders.status <> ALL (ARRAY['delivered'::text, 'cancelled'::text, 'refunded'::text]))) AS active_orders,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.business_memberships
          WHERE (business_memberships.verification_status = 'pending'::text)) AS pending_business_verifications,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.memberships
          WHERE (memberships.status = 'pending'::text)) AS pending_memberships;

GRANT SELECT ON TABLE "vantrelle_catalog"."manager_dashboard_summary" TO "authenticated";
