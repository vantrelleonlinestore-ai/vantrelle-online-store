CREATE TABLE "vantrelle_catalog"."order_items" (
  "id"               uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "order_id"         uuid                     NOT NULL,
  "product_id"       uuid,
  "product_name"     text                     NOT NULL,
  "sku"              text,
  "quantity"         integer                  NOT NULL,
  "unit_price_pence" integer                  NOT NULL,
  "line_total_pence" integer                  NOT NULL,
  "created_at"       timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "order_items_line_total_matches_quantity" CHECK ((line_total_pence = (quantity * unit_price_pence))),
  CONSTRAINT "order_items_line_total_pence_check" CHECK ((line_total_pence >= 0)),
  CONSTRAINT "order_items_pkey" PRIMARY KEY (id),
  CONSTRAINT "order_items_quantity_check" CHECK ((quantity > 0)),
  CONSTRAINT "order_items_unit_price_pence_check" CHECK ((unit_price_pence >= 0)),
  CONSTRAINT "order_items_order_id_fkey" FOREIGN KEY (order_id) REFERENCES vantrelle_catalog.orders(id) ON DELETE CASCADE,
  CONSTRAINT "order_items_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE SET NULL
);

ALTER TABLE "vantrelle_catalog"."order_items"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."order_items"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX order_items_order_id_idx ON vantrelle_catalog.order_items USING btree (order_id);

CREATE INDEX order_items_product_id_idx ON vantrelle_catalog.order_items USING btree (product_id);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."order_items"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "manager insert" ON "vantrelle_catalog"."order_items"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "manager update" ON "vantrelle_catalog"."order_items"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."order_items"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.orders o
  WHERE ((o.id = order_items.order_id) AND (o.user_id = ( SELECT auth.uid() AS uid)))))));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."order_items" TO "authenticated";
