CREATE TABLE "vantrelle_catalog"."notification_preferences" (
  "user_id"                 uuid                     NOT NULL,
  "in_site_enabled"         boolean                  NOT NULL DEFAULT true,
  "email_order_updates"     boolean                  NOT NULL DEFAULT true,
  "email_marketing"         boolean                  NOT NULL DEFAULT false,
  "browser_push_enabled"    boolean                  NOT NULL DEFAULT false,
  "updated_at"              timestamp with time zone NOT NULL DEFAULT now(),
  "email_delivery_updates"  boolean                  NOT NULL DEFAULT true,
  "email_support_updates"   boolean                  NOT NULL DEFAULT true,
  "email_gift_card_updates" boolean                  NOT NULL DEFAULT true,
  "staff_email_alerts"      boolean                  NOT NULL DEFAULT true,
  "staff_push_alerts"       boolean                  NOT NULL DEFAULT false,
  CONSTRAINT "notification_preferences_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "notification_preferences_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."notification_preferences"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."notification_preferences"
  FORCE ROW LEVEL SECURITY;

CREATE TRIGGER notification_preferences_updated_at
  BEFORE UPDATE ON vantrelle_catalog.notification_preferences
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.guard_notification_preference_updates();

CREATE POLICY "users manage own notification preferences" ON "vantrelle_catalog"."notification_preferences"
  FOR ALL
  TO "authenticated"
  USING ((user_id = ( SELECT auth.uid() AS uid)))
  WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."notification_preferences" TO "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."notification_preferences" TO "service_role";
