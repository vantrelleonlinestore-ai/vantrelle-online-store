CREATE TABLE "vantrelle_catalog"."order_deliveries" (
  "id"                 uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "order_id"           uuid                     NOT NULL,
  "shipping_method_id" uuid,
  "recipient_name"     text                     NOT NULL,
  "address_line_1"     text                     NOT NULL,
  "address_line_2"     text,
  "city"               text                     NOT NULL,
  "county"             text,
  "postcode"           text                     NOT NULL,
  "country_code"       text                     NOT NULL DEFAULT 'GB'::text,
  "tracking_company"   text,
  "tracking_number"    text,
  "tracking_url"       text,
  "delivery_status"    text                     NOT NULL DEFAULT 'not_dispatched'::text,
  "dispatched_at"      timestamp with time zone,
  "delivered_at"       timestamp with time zone,
  "created_at"         timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"         timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "order_deliveries_country_code_check" CHECK ((country_code = 'GB'::text)),
  CONSTRAINT "order_deliveries_delivery_status_check"
    CHECK
    ((delivery_status = ANY (ARRAY['not_dispatched'::text, 'processing'::text, 'dispatched'::text, 'in_transit'::text, 'delivered'::text, 'failed'::text, 'returned'::text]))),
  CONSTRAINT "order_deliveries_order_id_key" UNIQUE (order_id),
  CONSTRAINT "order_deliveries_pkey" PRIMARY KEY (id),
  CONSTRAINT "order_deliveries_order_id_fkey" FOREIGN KEY (order_id) REFERENCES vantrelle_catalog.orders(id) ON DELETE CASCADE,
  CONSTRAINT "order_deliveries_shipping_method_id_fkey" FOREIGN KEY (shipping_method_id) REFERENCES vantrelle_catalog.shipping_methods(id) ON DELETE SET NULL
);

ALTER TABLE "vantrelle_catalog"."order_deliveries"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."order_deliveries"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX order_deliveries_shipping_method_id_idx ON vantrelle_catalog.order_deliveries USING btree (shipping_method_id);

CREATE TRIGGER notify_delivery_changes
  AFTER INSERT OR UPDATE OF delivery_status ON vantrelle_catalog.order_deliveries
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.notify_delivery_changes();

CREATE POLICY "delivery admin delete" ON "vantrelle_catalog"."order_deliveries"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "delivery manager insert" ON "vantrelle_catalog"."order_deliveries"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "delivery manager update" ON "vantrelle_catalog"."order_deliveries"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_manager())
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "delivery owner or staff read" ON "vantrelle_catalog"."order_deliveries"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.orders o
  WHERE ((o.id = order_deliveries.order_id) AND (o.user_id = ( SELECT auth.uid() AS uid)))))));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."order_deliveries" TO "authenticated";
