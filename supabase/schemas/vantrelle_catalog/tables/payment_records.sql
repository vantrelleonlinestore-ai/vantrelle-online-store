CREATE TABLE "vantrelle_catalog"."payment_records" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "order_id"           uuid                     NOT NULL,
  "provider"           text                     NOT NULL,
  "provider_reference" text,
  "status"             text                     NOT NULL DEFAULT 'pending'::text,
  "amount_pence"       integer                  NOT NULL,
  "currency"           text                     NOT NULL DEFAULT 'GBP'::text,
  "created_at"         timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "payment_records_amount_pence_check" CHECK ((amount_pence >= 0)),
  CONSTRAINT "payment_records_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "payment_records_order_id_fkey" FOREIGN KEY (order_id) REFERENCES vantrelle_catalog.orders(id) ON DELETE RESTRICT,
  CONSTRAINT "payment_records_pkey" PRIMARY KEY (id),
  CONSTRAINT "payment_records_status_check" CHECK ((status = ANY (ARRAY['pending'::text, 'succeeded'::text, 'failed'::text, 'refunded'::text])))
);

ALTER TABLE "vantrelle_catalog"."payment_records"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."payment_records"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX payment_records_order_idx ON vantrelle_catalog.payment_records USING btree (order_id);

CREATE TRIGGER award_order_rewards_after_payment
  AFTER INSERT OR UPDATE OF status ON vantrelle_catalog.payment_records
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.award_order_rewards_after_payment();

CREATE POLICY "admin delete" ON "vantrelle_catalog"."payment_records"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."payment_records"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."payment_records"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."payment_records"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.orders o
  WHERE ((o.id = payment_records.order_id) AND (o.user_id = ( SELECT auth.uid() AS uid)))))));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."payment_records" TO "authenticated";
