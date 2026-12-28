CREATE VIEW "vantrelle_catalog"."cart_totals" WITH (security_invoker=true) AS  SELECT c.id AS cart_id,
    c.user_id,
    c.currency,
    (count(ci.id))::integer AS line_count,
    (COALESCE(sum(ci.quantity), (0)::bigint))::integer AS item_quantity,
    (COALESCE(sum(((COALESCE(v.price_pence, p.price_pence))::bigint * ci.quantity)), (0)::numeric))::bigint AS subtotal_pence
   FROM (((vantrelle_catalog.carts c
     LEFT JOIN vantrelle_catalog.cart_items ci ON ((ci.cart_id = c.id)))
     LEFT JOIN vantrelle_catalog.products p ON ((p.id = ci.product_id)))
     LEFT JOIN vantrelle_catalog.product_variants v ON (((v.id = ci.variant_id) AND (v.product_id = ci.product_id))))
  GROUP BY c.id, c.user_id, c.currency;

GRANT SELECT ON TABLE "vantrelle_catalog"."cart_totals" TO "authenticated";
