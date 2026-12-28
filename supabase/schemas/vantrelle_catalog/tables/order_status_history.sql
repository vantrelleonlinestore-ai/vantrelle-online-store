CREATE TABLE "vantrelle_catalog"."order_status_history" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "order_id"        uuid                     NOT NULL,
  "previous_status" text,
  "new_status"      text                     NOT NULL,
  "note"            text,
  "changed_by"      uuid,
  "created_at"      timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "order_status_history_changed_by_fkey" FOREIGN KEY (changed_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "order_status_history_new_status_check"
    CHECK ((new_status = ANY (ARRAY['pending'::text, 'paid'::text, 'processing'::text, 'shipped'::text, 'delivered'::text, 'cancelled'::text, 'refunded'::text]))),
  CONSTRAINT "order_status_history_pkey" PRIMARY KEY (id),
  CONSTRAINT "order_status_history_order_id_fkey" FOREIGN KEY (order_id) REFERENCES vantrelle_catalog.orders(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."order_status_history"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."order_status_history"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX order_status_history_changed_by_idx ON vantrelle_catalog.order_status_history USING btree (changed_by);

CREATE INDEX order_status_history_order_created_idx ON vantrelle_catalog.order_status_history USING btree (order_id, created_at DESC);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."order_status_history"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."order_status_history"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.orders o
  WHERE ((o.id = order_status_history.order_id) AND (o.user_id = ( SELECT auth.uid() AS uid)))))));

CREATE POLICY "staff insert as self" ON "vantrelle_catalog"."order_status_history"
  FOR INSERT
  TO "authenticated"
  WITH CHECK ((vantrelle_catalog.is_staff() AND (changed_by = ( SELECT auth.uid() AS uid))));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."order_status_history" TO "authenticated";
