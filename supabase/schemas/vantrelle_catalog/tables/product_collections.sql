CREATE TABLE "vantrelle_catalog"."product_collections" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "title"         text                     NOT NULL,
  "slug"          text                     NOT NULL,
  "description"   text,
  "status"        text                     NOT NULL DEFAULT 'draft'::text,
  "starts_at"     timestamp with time zone,
  "ends_at"       timestamp with time zone,
  "display_order" integer                  NOT NULL DEFAULT 0,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "product_collections_check" CHECK (((ends_at IS NULL) OR (starts_at IS NULL) OR (ends_at > starts_at))),
  CONSTRAINT "product_collections_display_order_check" CHECK ((display_order >= 0)),
  CONSTRAINT "product_collections_pkey" PRIMARY KEY (id),
  CONSTRAINT "product_collections_slug_key" UNIQUE (slug),
  CONSTRAINT "product_collections_status_check" CHECK ((status = ANY (ARRAY['draft'::text, 'published'::text, 'archived'::text])))
);

ALTER TABLE "vantrelle_catalog"."product_collections"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."product_collections"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX product_collections_status_order_idx ON vantrelle_catalog.product_collections USING btree (status, display_order);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."product_collections"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."product_collections"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."product_collections"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read live" ON "vantrelle_catalog"."product_collections"
  FOR SELECT
  TO "anon", "authenticated"
  USING ((vantrelle_catalog.is_staff() OR ((status = 'published'::text) AND ((starts_at IS NULL) OR (starts_at <= now())) AND ((ends_at IS NULL) OR (ends_at > now())))));

GRANT SELECT ON TABLE "vantrelle_catalog"."product_collections" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."product_collections" TO "authenticated";
