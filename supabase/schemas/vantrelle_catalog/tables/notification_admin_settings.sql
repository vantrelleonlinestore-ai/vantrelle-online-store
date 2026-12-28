CREATE TABLE "vantrelle_catalog"."notification_admin_settings" (
  "id"                               boolean                  NOT NULL DEFAULT true,
  "email_delivery_enabled"           boolean                  NOT NULL DEFAULT true,
  "browser_push_delivery_enabled"    boolean                  NOT NULL DEFAULT true,
  "customer_order_emails_enabled"    boolean                  NOT NULL DEFAULT true,
  "customer_delivery_emails_enabled" boolean                  NOT NULL DEFAULT true,
  "customer_support_emails_enabled"  boolean                  NOT NULL DEFAULT true,
  "gift_card_emails_enabled"         boolean                  NOT NULL DEFAULT true,
  "staff_alerts_enabled"             boolean                  NOT NULL DEFAULT true,
  "updated_at"                       timestamp with time zone NOT NULL DEFAULT now(),
  "updated_by"                       uuid,
  CONSTRAINT "notification_admin_settings_id_check" CHECK (id),
  CONSTRAINT "notification_admin_settings_pkey" PRIMARY KEY (id),
  CONSTRAINT "notification_admin_settings_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES auth.users(id)
);

ALTER TABLE "vantrelle_catalog"."notification_admin_settings"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."notification_admin_settings"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX notification_admin_settings_updated_by_idx ON vantrelle_catalog.notification_admin_settings USING btree (updated_by);

CREATE POLICY "service role manages notification admin settings" ON "vantrelle_catalog"."notification_admin_settings"
  FOR ALL
  TO "service_role"
  USING (true)
  WITH CHECK (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."notification_admin_settings" TO "service_role";
