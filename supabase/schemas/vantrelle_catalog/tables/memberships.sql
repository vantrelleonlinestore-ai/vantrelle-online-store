CREATE TABLE "vantrelle_catalog"."memberships" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"     uuid                     NOT NULL,
  "tier_id"     uuid                     NOT NULL,
  "card_number" character(16)            NOT NULL DEFAULT lpad(((floor((random() * ('10000000000000000'::bigint)::double precision)))::bigint)::text, 16, '0'::text),
  "status"      text                     NOT NULL DEFAULT 'pending'::text,
  "issued_at"   timestamp with time zone,
  "expires_at"  timestamp with time zone,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "memberships_card_number_key" UNIQUE (card_number),
  CONSTRAINT "memberships_pkey" PRIMARY KEY (id),
  CONSTRAINT "memberships_status_check" CHECK ((status = ANY (ARRAY['pending'::text, 'active'::text, 'suspended'::text, 'expired'::text]))),
  CONSTRAINT "memberships_tier_id_fkey" FOREIGN KEY (tier_id) REFERENCES vantrelle_catalog.membership_tiers(id),
  CONSTRAINT "memberships_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."memberships"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."memberships"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX memberships_tier_id_idx ON vantrelle_catalog.memberships USING btree (tier_id);

CREATE INDEX memberships_user_id_idx ON vantrelle_catalog.memberships USING btree (user_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."memberships"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager update" ON "vantrelle_catalog"."memberships"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "membership insert own pending or manager" ON "vantrelle_catalog"."memberships"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((vantrelle_catalog.is_manager() OR ((user_id = ( SELECT auth.uid() AS uid)) AND (status = 'pending'::text))));

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."memberships"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."memberships" TO "authenticated";
