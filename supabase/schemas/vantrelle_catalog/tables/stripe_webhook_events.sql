CREATE TABLE "vantrelle_catalog"."stripe_webhook_events" (
  "event_id"          text                     NOT NULL,
  "event_type"        text                     NOT NULL,
  "payload_sha256"    text,
  "received_at"       timestamp with time zone NOT NULL DEFAULT now(),
  "processed_at"      timestamp with time zone,
  "processing_status" text                     NOT NULL DEFAULT 'received'::text,
  "last_error"        text,
  CONSTRAINT "stripe_webhook_events_pkey" PRIMARY KEY (event_id),
  CONSTRAINT "stripe_webhook_events_processing_status_check" CHECK ((processing_status = ANY (ARRAY['received'::text, 'processing'::text, 'processed'::text, 'failed'::text])))
);

ALTER TABLE "vantrelle_catalog"."stripe_webhook_events"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."stripe_webhook_events"
  FORCE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."stripe_webhook_events" TO "service_role";
