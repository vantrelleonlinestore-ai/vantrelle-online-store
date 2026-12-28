CREATE TABLE "vantrelle_catalog"."content_pages" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "page_key"      text                     NOT NULL,
  "title"         text                     NOT NULL,
  "body_markdown" text                     NOT NULL DEFAULT ''::text,
  "status"        text                     NOT NULL DEFAULT 'draft'::text,
  "published_at"  timestamp with time zone,
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "content_pages_page_key_key" UNIQUE (page_key),
  CONSTRAINT "content_pages_pkey" PRIMARY KEY (id),
  CONSTRAINT "content_pages_status_check" CHECK ((status = ANY (ARRAY['draft'::text, 'published'::text, 'archived'::text])))
);

ALTER TABLE "vantrelle_catalog"."content_pages"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."content_pages"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."content_pages"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."content_pages"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."content_pages"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "public read published" ON "vantrelle_catalog"."content_pages"
  FOR SELECT
  TO "anon", "authenticated"
  USING (((status = 'published'::text) OR vantrelle_catalog.is_staff()));

GRANT SELECT ON TABLE "vantrelle_catalog"."content_pages" TO "anon";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."content_pages" TO "authenticated";
