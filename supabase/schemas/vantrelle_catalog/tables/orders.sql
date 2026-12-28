CREATE TABLE "vantrelle_catalog"."orders" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "order_number"   text
    NOT NULL DEFAULT ((('VAN-'::text || to_char(now(), 'YYYYMMDD'::text)) || '-'::text) || upper(substr(replace((gen_random_uuid())::text, '-'::text, ''::text), 1, 8))),
  "user_id"        uuid,
  "status"         text                     NOT NULL DEFAULT 'pending'::text,
  "subtotal_pence" integer                  NOT NULL DEFAULT 0,
  "shipping_pence" integer                  NOT NULL DEFAULT 0,
  "discount_pence" integer                  NOT NULL DEFAULT 0,
  "total_pence"    integer                  NOT NULL DEFAULT 0,
  "currency"       text                     NOT NULL DEFAULT 'GBP'::text,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "orders_currency_check" CHECK ((currency = 'GBP'::text)),
  CONSTRAINT "orders_discount_pence_check" CHECK ((discount_pence >= 0)),
  CONSTRAINT "orders_order_number_key" UNIQUE (order_number),
  CONSTRAINT "orders_pkey" PRIMARY KEY (id),
  CONSTRAINT "orders_shipping_pence_check" CHECK ((shipping_pence >= 0)),
  CONSTRAINT "orders_status_check"
    CHECK ((status = ANY (ARRAY['pending'::text, 'paid'::text, 'processing'::text, 'shipped'::text, 'delivered'::text, 'cancelled'::text, 'refunded'::text]))),
  CONSTRAINT "orders_subtotal_pence_check" CHECK ((subtotal_pence >= 0)),
  CONSTRAINT "orders_total_matches_components" CHECK ((total_pence = ((subtotal_pence + shipping_pence) - discount_pence))),
  CONSTRAINT "orders_total_pence_check" CHECK ((total_pence >= 0)),
  CONSTRAINT "orders_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL
);

ALTER TABLE "vantrelle_catalog"."orders"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."orders"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX orders_user_created_idx ON vantrelle_catalog.orders USING btree (user_id, created_at DESC);

CREATE TRIGGER guard_staff_update
  BEFORE UPDATE ON vantrelle_catalog.orders
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.guard_staff_update('status');

CREATE TRIGGER notify_order_changes
  AFTER INSERT OR UPDATE OF status ON vantrelle_catalog.orders
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.notify_order_changes();

CREATE POLICY "admin delete" ON "vantrelle_catalog"."orders"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."orders"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."orders"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "staff update" ON "vantrelle_catalog"."orders"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_staff())
  WITH CHECK (vantrelle_catalog.is_staff());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."orders" TO "authenticated";
