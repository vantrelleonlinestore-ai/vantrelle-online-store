CREATE TABLE "vantrelle_catalog"."promotions" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "code"           text                     NOT NULL,
  "description"    text,
  "discount_type"  text                     NOT NULL,
  "discount_value" integer                  NOT NULL,
  "starts_at"      timestamp with time zone,
  "ends_at"        timestamp with time zone,
  "is_active"      boolean                  NOT NULL DEFAULT false,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "promotions_check" CHECK (((ends_at IS NULL) OR (starts_at IS NULL) OR (ends_at > starts_at))),
  CONSTRAINT "promotions_code_key" UNIQUE (code),
  CONSTRAINT "promotions_discount_type_check" CHECK ((discount_type = ANY (ARRAY['percentage'::text, 'fixed_pence'::text]))),
  CONSTRAINT "promotions_discount_value_check" CHECK ((discount_value > 0)),
  CONSTRAINT "promotions_pkey" PRIMARY KEY (id)
);

ALTER TABLE "vantrelle_catalog"."promotions"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."promotions"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX promotions_active_idx ON vantrelle_catalog.promotions USING btree (is_active);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."promotions"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."promotions"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."promotions"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "staff read" ON "vantrelle_catalog"."promotions"
  FOR SELECT
  TO "authenticated"
  USING (vantrelle_catalog.is_staff());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."promotions" TO "authenticated";
