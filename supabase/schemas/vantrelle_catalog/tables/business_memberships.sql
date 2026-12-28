CREATE TABLE "vantrelle_catalog"."business_memberships" (
  "id"                  uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"             uuid                     NOT NULL,
  "business_name"       text                     NOT NULL,
  "business_email"      text,
  "requested_tier"      text                     NOT NULL DEFAULT 'purple'::text,
  "verification_status" text                     NOT NULL DEFAULT 'pending'::text,
  "reviewed_at"         timestamp with time zone,
  "created_at"          timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "business_memberships_pkey" PRIMARY KEY (id),
  CONSTRAINT "business_memberships_requested_tier_check" CHECK ((requested_tier = ANY (ARRAY['purple'::text, 'gold'::text, 'emergency_services'::text]))),
  CONSTRAINT "business_memberships_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "business_memberships_verification_status_check"
    CHECK ((verification_status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'needs_information'::text])))
);

ALTER TABLE "vantrelle_catalog"."business_memberships"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."business_memberships"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX business_memberships_user_id_idx ON vantrelle_catalog.business_memberships USING btree (user_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."business_memberships"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager review" ON "vantrelle_catalog"."business_memberships"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."business_memberships"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "request own" ON "vantrelle_catalog"."business_memberships"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((vantrelle_catalog.is_manager() OR ((user_id = ( SELECT auth.uid() AS uid)) AND ((verification_status IS NULL) OR (verification_status = 'pending'::text)))));

GRANT INSERT ("business_email") ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";

GRANT INSERT ("business_name") ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";

GRANT INSERT ("requested_tier") ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";

GRANT INSERT ("user_id") ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";

GRANT INSERT ("verification_status") ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";

GRANT DELETE, SELECT, UPDATE ON TABLE "vantrelle_catalog"."business_memberships" TO "authenticated";
