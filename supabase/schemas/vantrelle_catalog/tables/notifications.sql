CREATE TABLE "vantrelle_catalog"."notifications" (
  "id"                  uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "recipient_user_id"   uuid,
  "audience_role"       text,
  "notification_type"   text                     NOT NULL,
  "title"               text                     NOT NULL,
  "message"             text                     NOT NULL,
  "action_url"          text,
  "related_entity_type" text,
  "related_entity_id"   uuid,
  "metadata"            jsonb                    NOT NULL DEFAULT '{}'::jsonb,
  "created_at"          timestamp with time zone NOT NULL DEFAULT now(),
  "read_at"             timestamp with time zone,
  "expires_at"          timestamp with time zone,
  CONSTRAINT "notifications_message_length" CHECK (((length(message) >= 1) AND (length(message) <= 2000))),
  CONSTRAINT "notifications_pkey" PRIMARY KEY (id),
  CONSTRAINT "notifications_recipient_user_id_fkey" FOREIGN KEY (recipient_user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "notifications_single_audience" CHECK ((((recipient_user_id IS
    NOT NULL) AND (audience_role IS NULL)) OR ((recipient_user_id IS NULL) AND (audience_role = ANY (ARRAY['customer'::text, 'staff'::text, 'manager'::text, 'admin'::text]))))),
  CONSTRAINT "notifications_title_length" CHECK (((length(title) >= 1) AND (length(title) <= 160)))
);

ALTER TABLE "vantrelle_catalog"."notifications"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."notifications"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX notifications_created_idx ON vantrelle_catalog.notifications USING btree (created_at DESC);

CREATE INDEX notifications_role_unread_idx ON vantrelle_catalog.notifications USING btree (audience_role, created_at DESC)
  WHERE ((audience_role IS NOT NULL) AND (read_at IS NULL));

CREATE INDEX notifications_user_unread_idx ON vantrelle_catalog.notifications USING btree (recipient_user_id, created_at DESC)
  WHERE ((recipient_user_id IS NOT NULL) AND (read_at IS NULL));

CREATE TRIGGER enqueue_notification_deliveries
  AFTER INSERT ON vantrelle_catalog.notifications
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.enqueue_notification_deliveries();

CREATE POLICY "users mark own notifications read" ON "vantrelle_catalog"."notifications"
  FOR UPDATE
  TO "authenticated"
  USING (((recipient_user_id = ( SELECT auth.uid() AS uid)) OR ((recipient_user_id IS NULL) AND (audience_role = ( SELECT vantrelle_catalog.app_role() AS app_role)))))
  WITH CHECK (((recipient_user_id = ( SELECT auth.uid() AS uid)) OR ((recipient_user_id IS NULL) AND (audience_role = ( SELECT vantrelle_catalog.app_role() AS app_role)))));

CREATE POLICY "users read own and role notifications" ON "vantrelle_catalog"."notifications"
  FOR SELECT
  TO "authenticated"
  USING (((recipient_user_id = ( SELECT auth.uid() AS uid)) OR ((recipient_user_id IS NULL) AND (audience_role = ( SELECT vantrelle_catalog.app_role() AS app_role)))));

GRANT UPDATE ("read_at") ON TABLE "vantrelle_catalog"."notifications" TO "authenticated";

GRANT SELECT ON TABLE "vantrelle_catalog"."notifications" TO "authenticated";

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."notifications" TO "service_role";
