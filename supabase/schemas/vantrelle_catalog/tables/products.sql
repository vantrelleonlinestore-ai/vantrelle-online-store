CREATE TABLE "vantrelle_catalog"."products" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "category_id" uuid,
  "supplier_id" uuid,
  "name"        text                     NOT NULL,
  "slug"        text                     NOT NULL,
  "description" text,
  "price_pence" integer                  NOT NULL,
  "currency"    text                     NOT NULL DEFAULT 'GBP'::text,
  "image_url"   text,
  "status"      text                     NOT NULL DEFAULT 'draft'::text,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "products_category_id_fkey" FOREIGN KEY (category_id) REFERENCES vantrelle_catalog.categories(id),
  CONSTRAINT "products_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "products_pkey" PRIMARY KEY (id),
  CONSTRAINT "products_price_pence_check" CHECK ((price_pence >= 0)),
  CONSTRAINT "products_slug_key" UNIQUE (slug),
  CONSTRAINT "products_status_check" CHECK ((status = ANY (ARRAY['draft'::text, 'active'::text, 'archived'::text]))),
  CONSTRAINT "products_supplier_id_fkey" FOREIGN KEY (supplier_id) REFERENCES vantrelle_catalog.suppliers(id)
);

ALTER TABLE "vantrelle_catalog"."products"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."products"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX products_category_id_idx ON vantrelle_catalog.products USING btree (category_id);

CREATE INDEX products_supplier_id_idx ON vantrelle_catalog.products USING btree (supplier_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."products"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."products"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."products"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read active" ON "vantrelle_catalog"."products"
  FOR SELECT
  TO "anon", "authenticated"
  USING (((status = 'active'::text) OR vantrelle_catalog.is_staff()));

GRANT SELECT ON TABLE "vantrelle_catalog"."products" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."products" TO "authenticated";
