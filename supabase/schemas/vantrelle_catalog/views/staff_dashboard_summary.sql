CREATE VIEW "vantrelle_catalog"."staff_dashboard_summary" WITH (security_invoker=true) AS  SELECT ( SELECT count(*) AS count
           FROM vantrelle_catalog.orders
          WHERE (orders.status <> ALL (ARRAY['delivered'::text, 'cancelled'::text, 'refunded'::text]))) AS active_orders,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.support_tickets
          WHERE (support_tickets.status <> ALL (ARRAY['closed'::text, 'resolved'::text]))) AS open_support_tickets,
    ( SELECT count(*) AS count
           FROM vantrelle_catalog.admin_tasks
          WHERE (admin_tasks.status = 'open'::text)) AS open_tasks;

GRANT SELECT ON TABLE "vantrelle_catalog"."staff_dashboard_summary" TO "authenticated";
