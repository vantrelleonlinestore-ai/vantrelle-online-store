CREATE TABLE "vantrelle_catalog"."shipping_methods" (
  "id"                        uuid    NOT NULL DEFAULT gen_random_uuid(),
  "name"                      text    NOT NULL,
  "description"               text,
  "price_pence"               integer NOT NULL DEFAULT 0,
  "currency"                  text    NOT NULL DEFAULT 'GBP'::text,
  "estimated_min_days"        integer,
  "estimated_max_days"        integer,
  "is_active"                 boolean NOT NULL DEFAULT false,
  "minimum_order_total_pence" integer,
  CONSTRAINT "shipping_methods_check" CHECK (((estimated_max_days IS NULL) OR (estimated_min_days IS NULL) OR (estimated_max_days >= estimated_min_days))),
  CONSTRAINT "shipping_methods_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "shipping_methods_estimated_max_days_check" CHECK (((estimated_max_days IS NULL) OR (estimated_max_days >= 0))),
  CONSTRAINT "shipping_methods_estimated_min_days_check" CHECK (((estimated_min_days IS NULL) OR (estimated_min_days >= 0))),
  CONSTRAINT "shipping_methods_minimum_order_total_nonnegative" CHECK (((minimum_order_total_pence IS NULL) OR (minimum_order_total_pence >= 0))),
  CONSTRAINT "shipping_methods_name_key" UNIQUE (name),
  CONSTRAINT "shipping_methods_pkey" PRIMARY KEY (id),
  CONSTRAINT "shipping_methods_price_pence_check" CHECK ((price_pence >= 0))
);

ALTER TABLE "vantrelle_catalog"."shipping_methods"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."shipping_methods"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."shipping_methods"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."shipping_methods"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."shipping_methods"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read active" ON "vantrelle_catalog"."shipping_methods"
  FOR SELECT
  TO "anon", "authenticated"
  USING (((is_active = true) OR vantrelle_catalog.is_staff()));

GRANT SELECT ON TABLE "vantrelle_catalog"."shipping_methods" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."shipping_methods" TO "authenticated";
