CREATE TABLE "vantrelle_catalog"."product_variants" (
  "id"                     uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "product_id"             uuid                     NOT NULL,
  "sku"                    text,
  "option_name"            text                     NOT NULL,
  "option_value"           text                     NOT NULL,
  "stock_quantity"         integer                  NOT NULL DEFAULT 0,
  "created_at"             timestamp with time zone NOT NULL DEFAULT now(),
  "price_pence"            integer,
  "supplier_cost_amount"   numeric(12,2),
  "supplier_cost_currency" text,
  CONSTRAINT "product_variants_pkey" PRIMARY KEY (id),
  CONSTRAINT "product_variants_price_pence_nonnegative" CHECK (((price_pence IS NULL) OR (price_pence >= 0))),
  CONSTRAINT "product_variants_sku_key" UNIQUE (sku),
  CONSTRAINT "product_variants_stock_quantity_check" CHECK ((stock_quantity >= 0)),
  CONSTRAINT "product_variants_supplier_cost_nonnegative" CHECK (((supplier_cost_amount IS NULL) OR (supplier_cost_amount >= (0)::numeric))),
  CONSTRAINT "product_variants_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."product_variants"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."product_variants"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX product_variants_product_id_idx ON vantrelle_catalog.product_variants USING btree (product_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."product_variants"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."product_variants"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."product_variants"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read via product" ON "vantrelle_catalog"."product_variants"
  FOR SELECT
  TO "anon", "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.products p
  WHERE ((p.id = product_variants.product_id) AND (p.status = 'active'::text))))));

GRANT SELECT ON TABLE "vantrelle_catalog"."product_variants" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."product_variants" TO "authenticated";
