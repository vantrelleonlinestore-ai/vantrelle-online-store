CREATE TABLE "vantrelle_catalog"."suppliers" (
  "id"                     uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "name"                   text                     NOT NULL,
  "website"                text,
  "created_at"             timestamp with time zone NOT NULL DEFAULT now(),
  "integration_status"     text                     NOT NULL DEFAULT 'not_connected'::text,
  "catalogue_sync_status"  text                     NOT NULL DEFAULT 'not_started'::text,
  "order_sync_status"      text                     NOT NULL DEFAULT 'not_started'::text,
  "last_catalogue_sync_at" timestamp with time zone,
  "last_order_sync_at"     timestamp with time zone,
  "integration_notes"      text,
  CONSTRAINT "suppliers_catalogue_sync_status_check" CHECK ((catalogue_sync_status = ANY (ARRAY['not_started'::text, 'pending'::text, 'complete'::text, 'error'::text]))),
  CONSTRAINT "suppliers_integration_status_check" CHECK ((integration_status = ANY (ARRAY['not_connected'::text, 'pending_setup'::text, 'connected'::text, 'error'::text]))),
  CONSTRAINT "suppliers_order_sync_status_check" CHECK ((order_sync_status = ANY (ARRAY['not_started'::text, 'pending'::text, 'complete'::text, 'error'::text]))),
  CONSTRAINT "suppliers_pkey" PRIMARY KEY (id)
);

ALTER TABLE "vantrelle_catalog"."suppliers"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."suppliers"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."suppliers"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."suppliers"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."suppliers"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "staff read" ON "vantrelle_catalog"."suppliers"
  FOR SELECT
  TO "authenticated"
  USING (vantrelle_catalog.is_staff());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."suppliers" TO "authenticated";
