CREATE TABLE "vantrelle_catalog"."customer_accounts" (
  "user_id"      uuid                     NOT NULL,
  "display_name" text,
  "created_at"   timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"   timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "customer_accounts_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "customer_accounts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."customer_accounts"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."customer_accounts"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."customer_accounts"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "create own" ON "vantrelle_catalog"."customer_accounts"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."customer_accounts"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "update own or manager" ON "vantrelle_catalog"."customer_accounts"
  FOR UPDATE
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_manager()))
  WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_manager()));

GRANT UPDATE ("display_name") ON TABLE "vantrelle_catalog"."customer_accounts" TO "authenticated";

GRANT UPDATE ("updated_at") ON TABLE "vantrelle_catalog"."customer_accounts" TO "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."customer_accounts" TO "authenticated";
