CREATE TABLE "vantrelle_catalog"."gift_cards" (
  "id"                    uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "code_hash"             text                     NOT NULL,
  "initial_value_pence"   integer                  NOT NULL,
  "remaining_value_pence" integer                  NOT NULL,
  "currency"              text                     NOT NULL DEFAULT 'GBP'::text,
  "status"                text                     NOT NULL DEFAULT 'inactive'::text,
  "expires_at"            timestamp with time zone,
  "created_at"            timestamp with time zone NOT NULL DEFAULT now(),
  "purchaser_user_id"     uuid,
  "recipient_email"       text,
  "recipient_name"        text,
  "sender_name"           text,
  "gift_message"          text,
  "payment_reference"     text,
  "paid_at"               timestamp with time zone,
  "activated_at"          timestamp with time zone,
  "delivered_at"          timestamp with time zone,
  "delivery_status"       text                     NOT NULL DEFAULT 'pending'::text,
  "updated_at"            timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "gift_cards_check" CHECK (((remaining_value_pence >= 0) AND (remaining_value_pence <= initial_value_pence))),
  CONSTRAINT "gift_cards_code_hash_key" UNIQUE (code_hash),
  CONSTRAINT "gift_cards_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "gift_cards_delivery_status_check" CHECK ((delivery_status = ANY (ARRAY['pending'::text, 'queued'::text, 'sent'::text, 'failed'::text, 'not_required'::text]))),
  CONSTRAINT "gift_cards_initial_value_pence_check" CHECK ((initial_value_pence > 0)),
  CONSTRAINT "gift_cards_max_value_check" CHECK ((initial_value_pence <= 100000)),
  CONSTRAINT "gift_cards_pkey" PRIMARY KEY (id),
  CONSTRAINT "gift_cards_purchaser_user_id_fkey" FOREIGN KEY (purchaser_user_id) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "gift_cards_status_check" CHECK ((status = ANY (ARRAY['inactive'::text, 'active'::text, 'redeemed'::text, 'expired'::text, 'cancelled'::text])))
);

ALTER TABLE "vantrelle_catalog"."gift_cards"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."gift_cards"
  FORCE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX gift_cards_payment_reference_uidx ON vantrelle_catalog.gift_cards USING btree (payment_reference)
  WHERE (payment_reference IS NOT NULL);

CREATE INDEX gift_cards_purchaser_user_idx ON vantrelle_catalog.gift_cards USING btree (purchaser_user_id);

CREATE INDEX gift_cards_recipient_email_idx ON vantrelle_catalog.gift_cards USING btree (lower(recipient_email))
  WHERE (recipient_email IS NOT NULL);

CREATE TRIGGER notify_gift_card_changes
  AFTER INSERT OR UPDATE OF paid_at, delivery_status ON vantrelle_catalog.gift_cards
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.notify_gift_card_changes();

CREATE POLICY "admin delete" ON "vantrelle_catalog"."gift_cards"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "admin or manager update gift cards" ON "vantrelle_catalog"."gift_cards"
  FOR UPDATE
  TO "authenticated"
  USING ((vantrelle_catalog.is_admin() OR vantrelle_catalog.is_manager()))
  WITH CHECK ((vantrelle_catalog.is_admin() OR vantrelle_catalog.is_manager()));

CREATE POLICY "customer admin or manager read gift cards" ON "vantrelle_catalog"."gift_cards"
  FOR SELECT
  TO "authenticated"
  USING (((purchaser_user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_admin() OR vantrelle_catalog.is_manager()));

CREATE POLICY "manager insert" ON "vantrelle_catalog"."gift_cards"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."gift_cards" TO "authenticated";
