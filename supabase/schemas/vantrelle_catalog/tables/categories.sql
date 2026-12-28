CREATE TABLE "vantrelle_catalog"."categories" (
  "id"         uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"       text                     NOT NULL,
  "slug"       text                     NOT NULL,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "categories_name_key" UNIQUE (name),
  CONSTRAINT "categories_pkey" PRIMARY KEY (id),
  CONSTRAINT "categories_slug_key" UNIQUE (slug)
);

ALTER TABLE "vantrelle_catalog"."categories"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."categories"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."categories"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."categories"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."categories"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read" ON "vantrelle_catalog"."categories"
  FOR SELECT
  TO "anon", "authenticated"
  USING (true);

GRANT SELECT ON TABLE "vantrelle_catalog"."categories" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."categories" TO "authenticated";
