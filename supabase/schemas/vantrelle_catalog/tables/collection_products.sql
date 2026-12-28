CREATE TABLE "vantrelle_catalog"."collection_products" (
  "collection_id" uuid                     NOT NULL,
  "product_id"    uuid                     NOT NULL,
  "display_order" integer                  NOT NULL DEFAULT 0,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "collection_products_display_order_check" CHECK ((display_order >= 0)),
  CONSTRAINT "collection_products_pkey" PRIMARY KEY (collection_id, product_id),
  CONSTRAINT "collection_products_collection_id_fkey" FOREIGN KEY (collection_id) REFERENCES vantrelle_catalog.product_collections(id) ON DELETE CASCADE,
  CONSTRAINT "collection_products_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."collection_products"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."collection_products"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX collection_products_product_idx ON vantrelle_catalog.collection_products USING btree (product_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."collection_products"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."collection_products"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."collection_products"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read via collection" ON "vantrelle_catalog"."collection_products"
  FOR SELECT
  TO "anon", "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.product_collections c
  WHERE
    ((c.id = collection_products.collection_id) AND (c.status = 'published'::text) AND ((c.starts_at IS NULL) OR (c.starts_at <= now())) AND ((c.ends_at IS NULL) OR (c.ends_at >
    now())))))));

GRANT SELECT ON TABLE "vantrelle_catalog"."collection_products" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."collection_products" TO "authenticated";
