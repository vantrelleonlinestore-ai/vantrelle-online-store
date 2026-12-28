CREATE TABLE "vantrelle_catalog"."product_images" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "product_id"    uuid                     NOT NULL,
  "image_url"     text                     NOT NULL,
  "alt_text"      text,
  "display_order" integer                  NOT NULL DEFAULT 0,
  "is_primary"    boolean                  NOT NULL DEFAULT false,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "product_images_display_order_check" CHECK ((display_order >= 0)),
  CONSTRAINT "product_images_pkey" PRIMARY KEY (id),
  CONSTRAINT "product_images_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."product_images"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."product_images"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX product_images_product_order_idx ON vantrelle_catalog.product_images USING btree (product_id, display_order);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."product_images"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."product_images"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."product_images"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read via product" ON "vantrelle_catalog"."product_images"
  FOR SELECT
  TO "anon", "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.products p
  WHERE ((p.id = product_images.product_id) AND (p.status = 'active'::text))))));

GRANT SELECT ON TABLE "vantrelle_catalog"."product_images" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."product_images" TO "authenticated";
