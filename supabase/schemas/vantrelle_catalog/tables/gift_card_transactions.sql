CREATE TABLE "vantrelle_catalog"."gift_card_transactions" (
  "id"               uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "gift_card_id"     uuid                     NOT NULL,
  "order_id"         uuid,
  "transaction_type" text                     NOT NULL,
  "amount_pence"     integer                  NOT NULL,
  "currency"         text                     NOT NULL DEFAULT 'GBP'::text,
  "reference"        text,
  "created_by"       uuid,
  "created_at"       timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "gift_card_transactions_amount_pence_check" CHECK ((amount_pence > 0)),
  CONSTRAINT "gift_card_transactions_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "gift_card_transactions_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "gift_card_transactions_pkey" PRIMARY KEY (id),
  CONSTRAINT "gift_card_transactions_transaction_type_check"
    CHECK ((transaction_type = ANY (ARRAY['issue'::text, 'redeem'::text, 'refund'::text, 'adjustment'::text, 'expire'::text]))),
  CONSTRAINT "gift_card_transactions_gift_card_id_fkey" FOREIGN KEY (gift_card_id) REFERENCES vantrelle_catalog.gift_cards(id) ON DELETE RESTRICT,
  CONSTRAINT "gift_card_transactions_order_id_fkey" FOREIGN KEY (order_id) REFERENCES vantrelle_catalog.orders(id) ON DELETE SET NULL
);

ALTER TABLE "vantrelle_catalog"."gift_card_transactions"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."gift_card_transactions"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX gift_card_transactions_created_by_idx ON vantrelle_catalog.gift_card_transactions USING btree (created_by);

CREATE INDEX gift_card_transactions_gift_card_id_idx ON vantrelle_catalog.gift_card_transactions USING btree (gift_card_id);

CREATE INDEX gift_card_transactions_order_id_idx ON vantrelle_catalog.gift_card_transactions USING btree (order_id);

CREATE POLICY "admin or manager read gift card transactions" ON "vantrelle_catalog"."gift_card_transactions"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_admin() OR vantrelle_catalog.is_manager()));

CREATE POLICY "gift card transactions manager insert" ON "vantrelle_catalog"."gift_card_transactions"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((vantrelle_catalog.is_manager() AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));

GRANT INSERT, SELECT ON TABLE "vantrelle_catalog"."gift_card_transactions" TO "authenticated";
