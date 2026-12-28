CREATE TABLE "vantrelle_catalog"."product_attributes" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "product_id"      uuid                     NOT NULL,
  "attribute_name"  text                     NOT NULL,
  "attribute_value" text                     NOT NULL,
  "created_at"      timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "product_attributes_pkey" PRIMARY KEY (id),
  CONSTRAINT "product_attributes_product_id_attribute_name_attribute_valu_key" UNIQUE (product_id, attribute_name, attribute_value),
  CONSTRAINT "product_attributes_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."product_attributes"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."product_attributes"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX product_attributes_product_idx ON vantrelle_catalog.product_attributes USING btree (product_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."product_attributes"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."product_attributes"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."product_attributes"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read via product" ON "vantrelle_catalog"."product_attributes"
  FOR SELECT
  TO "anon", "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.products p
  WHERE ((p.id = product_attributes.product_id) AND (p.status = 'active'::text))))));

GRANT SELECT ON TABLE "vantrelle_catalog"."product_attributes" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."product_attributes" TO "authenticated";
