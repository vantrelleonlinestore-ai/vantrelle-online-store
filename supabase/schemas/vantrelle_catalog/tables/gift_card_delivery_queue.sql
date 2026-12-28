CREATE TABLE "vantrelle_catalog"."gift_card_delivery_queue" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "gift_card_id"    uuid                     NOT NULL,
  "recipient_email" text                     NOT NULL,
  "encrypted_code"  text                     NOT NULL,
  "status"          text                     NOT NULL DEFAULT 'queued'::text,
  "attempts"        integer                  NOT NULL DEFAULT 0,
  "last_error"      text,
  "created_at"      timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"      timestamp with time zone NOT NULL DEFAULT now(),
  "sent_at"         timestamp with time zone,
  CONSTRAINT "gift_card_delivery_queue_attempts_check" CHECK ((attempts >= 0)),
  CONSTRAINT "gift_card_delivery_queue_gift_card_id_key" UNIQUE (gift_card_id),
  CONSTRAINT "gift_card_delivery_queue_pkey" PRIMARY KEY (id),
  CONSTRAINT "gift_card_delivery_queue_status_check" CHECK ((status = ANY (ARRAY['queued'::text, 'sending'::text, 'sent'::text, 'failed'::text]))),
  CONSTRAINT "gift_card_delivery_queue_gift_card_id_fkey" FOREIGN KEY (gift_card_id) REFERENCES vantrelle_catalog.gift_cards(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."gift_card_delivery_queue"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."gift_card_delivery_queue"
  FORCE ROW LEVEL SECURITY;

GRANT DELETE, INSERT, MAINTAIN, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE "vantrelle_catalog"."gift_card_delivery_queue" TO "service_role";
