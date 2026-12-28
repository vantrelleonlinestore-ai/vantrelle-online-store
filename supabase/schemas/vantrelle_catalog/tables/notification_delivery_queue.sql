CREATE TABLE "vantrelle_catalog"."notification_delivery_queue" (
  "id"                  uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "notification_id"     uuid                     NOT NULL,
  "recipient_user_id"   uuid                     NOT NULL,
  "channel"             text                     NOT NULL,
  "status"              text                     NOT NULL DEFAULT 'queued'::text,
  "attempts"            integer                  NOT NULL DEFAULT 0,
  "next_attempt_at"     timestamp with time zone NOT NULL DEFAULT now(),
  "provider_message_id" text,
  "last_error"          text,
  "created_at"          timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"          timestamp with time zone NOT NULL DEFAULT now(),
  "sent_at"             timestamp with time zone,
  CONSTRAINT "notification_delivery_queue_attempts_check" CHECK ((attempts >= 0)),
  CONSTRAINT "notification_delivery_queue_channel_check" CHECK ((channel = ANY (ARRAY['email'::text, 'push'::text]))),
  CONSTRAINT "notification_delivery_queue_notification_id_recipient_user__key" UNIQUE (notification_id, recipient_user_id, channel),
  CONSTRAINT "notification_delivery_queue_pkey" PRIMARY KEY (id),
  CONSTRAINT "notification_delivery_queue_recipient_user_id_fkey" FOREIGN KEY (recipient_user_id) REFERENCES auth.users(id) ON DELETE CASCADE,
  CONSTRAINT "notification_delivery_queue_status_check" CHECK ((status = ANY (ARRAY['queued'::text, 'processing'::text, 'sent'::text, 'failed'::text, 'skipped'::text]))),
  CONSTRAINT "notification_delivery_queue_notification_id_fkey" FOREIGN KEY (notification_id) REFERENCES vantrelle_catalog.notifications(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."notification_delivery_queue"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."notification_delivery_queue"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX notification_delivery_queue_ready_idx ON vantrelle_catalog.notification_delivery_queue USING btree (channel, status, next_attempt_at)
  WHERE (status = ANY (ARRAY['queued'::text, 'failed'::text]));

CREATE INDEX notification_delivery_queue_recipient_user_id_idx ON vantrelle_catalog.notification_delivery_queue USING btree (recipient_user_id);

CREATE POLICY "service role manages notification delivery queue" ON "vantrelle_catalog"."notification_delivery_queue"
  FOR ALL
  TO "service_role"
  USING (true)
  WITH CHECK (true);

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."notification_delivery_queue" TO "service_role";
