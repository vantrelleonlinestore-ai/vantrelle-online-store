CREATE TABLE "vantrelle_catalog"."browser_push_subscriptions" (
  "id"          uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"     uuid                     NOT NULL,
  "endpoint"    text                     NOT NULL,
  "p256dh"      text                     NOT NULL,
  "auth_secret" text                     NOT NULL,
  "user_agent"  text,
  "created_at"  timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"  timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "browser_push_subscriptions_pkey" PRIMARY KEY (id),
  CONSTRAINT "browser_push_subscriptions_user_id_endpoint_key" UNIQUE (user_id, endpoint),
  CONSTRAINT "browser_push_subscriptions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."browser_push_subscriptions"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."browser_push_subscriptions"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "users manage own browser push subscriptions" ON "vantrelle_catalog"."browser_push_subscriptions"
  FOR ALL
  TO "authenticated"
  USING ((user_id = ( SELECT auth.uid() AS uid)))
  WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."browser_push_subscriptions" TO "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."browser_push_subscriptions" TO "service_role";
