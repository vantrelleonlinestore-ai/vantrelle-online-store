CREATE TABLE "vantrelle_catalog"."membership_tiers" (
  "id"          uuid NOT NULL DEFAULT gen_random_uuid(),
  "name"        text NOT NULL,
  "colour"      text NOT NULL,
  "description" text,
  CONSTRAINT "membership_tiers_name_key" UNIQUE (name),
  CONSTRAINT "membership_tiers_pkey" PRIMARY KEY (id)
);

ALTER TABLE "vantrelle_catalog"."membership_tiers"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."membership_tiers"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."membership_tiers"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."membership_tiers"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."membership_tiers"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read" ON "vantrelle_catalog"."membership_tiers"
  FOR SELECT
  TO "anon", "authenticated"
  USING (true);

GRANT SELECT ON TABLE "vantrelle_catalog"."membership_tiers" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."membership_tiers" TO "authenticated";
