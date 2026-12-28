CREATE TABLE "vantrelle_catalog"."reward_transactions" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"        uuid                     NOT NULL,
  "reward_type"    text                     NOT NULL,
  "amount"         bigint                   NOT NULL,
  "reason"         text                     NOT NULL,
  "reference_type" text,
  "reference_id"   uuid,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "reward_transactions_amount_check" CHECK ((amount <> 0)),
  CONSTRAINT "reward_transactions_pkey" PRIMARY KEY (id),
  CONSTRAINT "reward_transactions_reward_type_check" CHECK ((reward_type = ANY (ARRAY['points'::text, 'cash'::text, 'gift_card'::text]))),
  CONSTRAINT "reward_transactions_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."reward_transactions"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."reward_transactions"
  FORCE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX reward_transactions_order_points_earned_once ON vantrelle_catalog.reward_transactions USING btree (user_id, reference_type, reference_id, reason)
  WHERE ((reward_type = 'points'::text) AND (reference_type = 'order'::text) AND (reason = 'purchase_earned'::text));

CREATE UNIQUE INDEX reward_transactions_order_points_refunded_once ON vantrelle_catalog.reward_transactions USING btree (user_id, reference_type, reference_id, reason)
  WHERE ((reward_type = 'points'::text) AND (reference_type = 'order'::text) AND (reason = 'purchase_refunded'::text));

CREATE INDEX reward_transactions_user_created_idx ON vantrelle_catalog.reward_transactions USING btree (user_id, created_at DESC);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."reward_transactions"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."reward_transactions"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."reward_transactions"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."reward_transactions"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."reward_transactions" TO "authenticated";
