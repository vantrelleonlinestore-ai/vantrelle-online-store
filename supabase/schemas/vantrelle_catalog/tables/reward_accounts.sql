CREATE TABLE "vantrelle_catalog"."reward_accounts" (
  "user_id"                 uuid                     NOT NULL,
  "points_balance"          bigint                   NOT NULL DEFAULT 0,
  "cash_balance_pence"      bigint                   NOT NULL DEFAULT 0,
  "gift_card_balance_pence" bigint                   NOT NULL DEFAULT 0,
  "updated_at"              timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "reward_accounts_cash_balance_pence_check" CHECK ((cash_balance_pence >= 0)),
  CONSTRAINT "reward_accounts_gift_card_balance_pence_check" CHECK ((gift_card_balance_pence >= 0)),
  CONSTRAINT "reward_accounts_pkey" PRIMARY KEY (user_id),
  CONSTRAINT "reward_accounts_points_balance_check" CHECK ((points_balance >= 0)),
  CONSTRAINT "reward_accounts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."reward_accounts"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."reward_accounts"
  FORCE ROW LEVEL SECURITY;

CREATE POLICY "admin delete" ON "vantrelle_catalog"."reward_accounts"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."reward_accounts"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."reward_accounts"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."reward_accounts"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."reward_accounts" TO "authenticated";
