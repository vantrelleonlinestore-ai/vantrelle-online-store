CREATE TABLE "vantrelle_catalog"."supplier_products" (
  "id"                          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "supplier_id"                 uuid                     NOT NULL,
  "product_id"                  uuid                     NOT NULL,
  "supplier_sku"                text,
  "supplier_product_url"        text,
  "supplier_cost_pence"         integer,
  "availability_status"         text                     NOT NULL DEFAULT 'unknown'::text,
  "last_checked_at"             timestamp with time zone,
  "created_at"                  timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"                  timestamp with time zone NOT NULL DEFAULT now(),
  "supplier_cost_amount"        numeric(12,2),
  "supplier_cost_currency"      text,
  "shipping_cost_amount"        numeric(12,2),
  "shipping_cost_currency"      text,
  "estimated_delivery_min_days" integer,
  "estimated_delivery_max_days" integer,
  "warehouse_location"          text,
  "tracking_status"             text                     NOT NULL DEFAULT 'unknown'::text,
  "stock_quantity"              integer,
  CONSTRAINT "supplier_products_availability_status_check"
    CHECK ((availability_status = ANY (ARRAY['unknown'::text, 'in_stock'::text, 'out_of_stock'::text, 'discontinued'::text]))),
  CONSTRAINT "supplier_products_cost_amount_nonnegative" CHECK (((supplier_cost_amount IS NULL) OR (supplier_cost_amount >= (0)::numeric))),
  CONSTRAINT "supplier_products_cost_currency_format" CHECK (((supplier_cost_currency IS NULL) OR (supplier_cost_currency ~ '^[A-Z]{3}$'::text))),
  CONSTRAINT "supplier_products_delivery_days_valid"
    CHECK
    ((((estimated_delivery_min_days IS NULL) OR (estimated_delivery_min_days >= 0)) AND ((estimated_delivery_max_days IS NULL) OR (estimated_delivery_max_days >= 0)) AND
    ((estimated_delivery_min_days IS NULL) OR (estimated_delivery_max_days IS NULL) OR (estimated_delivery_max_days >= estimated_delivery_min_days)))),
  CONSTRAINT "supplier_products_pkey" PRIMARY KEY (id),
  CONSTRAINT "supplier_products_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE CASCADE,
  CONSTRAINT "supplier_products_shipping_amount_nonnegative" CHECK (((shipping_cost_amount IS NULL) OR (shipping_cost_amount >= (0)::numeric))),
  CONSTRAINT "supplier_products_shipping_currency_format" CHECK (((shipping_cost_currency IS NULL) OR (shipping_cost_currency ~ '^[A-Z]{3}$'::text))),
  CONSTRAINT "supplier_products_stock_quantity_nonnegative" CHECK (((stock_quantity IS NULL) OR (stock_quantity >= 0))),
  CONSTRAINT "supplier_products_supplier_cost_pence_check" CHECK (((supplier_cost_pence IS NULL) OR (supplier_cost_pence >= 0))),
  CONSTRAINT "supplier_products_supplier_id_product_id_key" UNIQUE (supplier_id, product_id),
  CONSTRAINT "supplier_products_supplier_id_supplier_sku_key" UNIQUE (supplier_id, supplier_sku),
  CONSTRAINT "supplier_products_tracking_status_valid" CHECK ((tracking_status = ANY (ARRAY['unknown'::text, 'available'::text, 'unavailable'::text]))),
  CONSTRAINT "supplier_products_supplier_id_fkey" FOREIGN KEY (supplier_id) REFERENCES vantrelle_catalog.suppliers(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."supplier_products"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."supplier_products"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX supplier_products_product_idx ON vantrelle_catalog.supplier_products USING btree (product_id);

CREATE INDEX supplier_products_supplier_idx ON vantrelle_catalog.supplier_products USING btree (supplier_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."supplier_products"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."supplier_products"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager read" ON "vantrelle_catalog"."supplier_products"
  FOR SELECT
  TO "authenticated"
  USING (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."supplier_products"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."supplier_products" TO "authenticated";
