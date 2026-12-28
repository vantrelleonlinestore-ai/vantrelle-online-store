CREATE TABLE "vantrelle_catalog"."carts" (
  "id"         uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"    uuid                     NOT NULL,
  "status"     text                     NOT NULL DEFAULT 'active'::text,
  "currency"   text                     NOT NULL DEFAULT 'GBP'::text,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "carts_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "carts_pkey" PRIMARY KEY (id),
  CONSTRAINT "carts_status_check" CHECK ((status = ANY (ARRAY['active'::text, 'converted'::text, 'abandoned'::text]))),
  CONSTRAINT "carts_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."carts"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."carts"
  FORCE ROW LEVEL SECURITY;

CREATE UNIQUE INDEX carts_one_active_per_user ON vantrelle_catalog.carts USING btree (user_id)
  WHERE (status = 'active'::text);

CREATE POLICY "cart owner delete" ON "vantrelle_catalog"."carts"
  FOR DELETE
  TO "authenticated"
  USING ((user_id = ( SELECT auth.uid() AS uid)));

CREATE POLICY "cart owner insert" ON "vantrelle_catalog"."carts"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

CREATE POLICY "cart owner read" ON "vantrelle_catalog"."carts"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "cart owner update" ON "vantrelle_catalog"."carts"
  FOR UPDATE
  TO "authenticated"
  USING ((user_id = ( SELECT auth.uid() AS uid)))
  WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."carts" TO "authenticated";
